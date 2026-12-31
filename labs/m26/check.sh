#!/usr/bin/env bash
# Helper of checks.json, optional.checks.json and broken/checks.json: the checks that need more than one command or a wait.
# Requests to a Service address come from a throwaway container on the Docker network "kind" (it works on every platform; a request from
# the host to the load balancer address works on Linux only). A case that creates something creates it under its own name (check-*)
# and removes it again. A case that waits waits with a bounded loop. A case NEVER prints a Secret value or a token.
# Usage: check.sh lb-address | lb-request | node-request | lb-vote-stored | source-ip-kept | alias-works | no-demo-left
# Prints one word on success and a short reason otherwise. Exit codes: 0 ran (read the output), 2 wrong call.
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
K="kubectl --context kind-k8s-lab"
N="-n instavote"
IMG="busybox:1.37.0"
kind_run() { docker run --rm --network kind "$IMG" "$@"; }
lb_ip() { $K get service vote-lb $N -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null; }
case "${1:-}" in
  lb-address)   # the address of vote-lb is one MetalLB took from the pool computed from the kind network
    range="$("$here/../platform/metallb/install.sh" range 2>/dev/null)"
    pre="${range%.*-*}"       # first three octets of the pool start
    for _ in $(seq 1 30); do
      ip="$(lb_ip)"
      case "$ip" in "$pre".*) echo "address-from-pool"; exit 0 ;; esac
      sleep 2
    done
    echo "vote-lb has address '${ip:-none}', pool is $range" ;;
  lb-request)   # a request to the load balancer address is answered by the web front end
    for _ in $(seq 1 15); do
      ip="$(lb_ip)"
      [[ -n "$ip" ]] && out="$(kind_run wget -qO- -T 5 "http://$ip/version" 2>&1)" && { echo "$out" | grep -q '"service":"vote"' && { echo answered; exit 0; }; }
      sleep 2
    done
    echo "no answer from ${ip:-no address}: ${out:-}" | head -n 2 ;;
  node-request)   # the node port answers on a node of the kind network
    node="$($K get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}')"
    for _ in $(seq 1 15); do
      out="$(kind_run wget -qO- -T 5 "http://$node:30080/version" 2>&1)" && { echo "$out" | grep -q '"service":"vote"' && { echo answered; exit 0; }; }
      sleep 2
    done
    echo "no answer from $node:30080: ${out:-}" | head -n 2 ;;
  lb-vote-stored)   # a vote sent through the load balancer address reaches the table votes
    id="check-$RANDOM$RANDOM"; ok=no
    for _ in $(seq 1 10); do
      ip="$(lb_ip)"
      [[ -n "$ip" ]] && kind_run wget -qO- -T 10 --header 'Content-Type: application/json' --header "X-Voter-ID: $id" --post-data '{"choice":"cats"}' "http://$ip/vote" >/dev/null 2>&1 && { ok=yes; break; }
      sleep 2
    done
    [[ $ok == yes ]] || { echo "the vote was not accepted"; exit 0; }
    for _ in $(seq 1 30); do
      n="$($K exec deploy/db $N -- sh -c "psql -U \"\$POSTGRES_USER\" -d votes -tA -c \"select count(*) from votes where voter_id='$id'\"" 2>/dev/null)"
      [[ "$n" == 1 ]] && { echo stored; exit 0; }
      sleep 1
    done
    echo "the vote did not reach the table" ;;
  source-ip-kept)   # with externalTrafficPolicy Local the pod logs the client's address; with Cluster it does not
    $K delete deployment,service check-src $N --ignore-not-found --wait=true --timeout=90s >/dev/null 2>&1
    cat <<Y | $K apply $N -f - >/dev/null 2>&1
apiVersion: apps/v1
kind: Deployment
metadata: {name: check-src, labels: {app.kubernetes.io/name: check-src, app.kubernetes.io/part-of: instavote}}
spec:
  replicas: 1
  selector: {matchLabels: {app.kubernetes.io/name: check-src}}
  template:
    metadata: {labels: {app.kubernetes.io/name: check-src}}
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: web
          image: $IMG
          command: [sh, -c, 'mkdir -p /www; echo ok > /www/index.html; exec httpd -f -vv -p 8080 -h /www']
---
apiVersion: v1
kind: Service
metadata: {name: check-src, labels: {app.kubernetes.io/name: check-src, app.kubernetes.io/part-of: instavote}}
spec:
  type: LoadBalancer
  selector: {app.kubernetes.io/name: check-src}
  ports: [{port: 80, targetPort: 8080}]
Y
    $K rollout status deployment/check-src $N --timeout=120s >/dev/null 2>&1
    ip=""
    for _ in $(seq 1 30); do ip="$($K get service check-src $N -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null)"; [[ -n "$ip" ]] && break; sleep 2; done
    seen() {   # seen <policy>: the client address the pod logged for a request sent from a container with a known address
      $K patch service check-src $N -p "{\"spec\":{\"externalTrafficPolicy\":\"$1\"}}" >/dev/null 2>&1
      sleep 5
      local me=""
      for _ in $(seq 1 10); do
        me="$(kind_run sh -c "wget -qO- -T 5 http://$ip/ >/dev/null 2>&1 && hostname -i")" && [[ -n "$me" ]] && break
        sleep 2
      done
      sleep 1
      echo "$me $($K logs deploy/check-src $N --tail=3 2>/dev/null | grep -o '::ffff:[0-9.]*' | tail -1 | sed 's/::ffff://')"
    }
    cl="$(seen Cluster)"; lo="$(seen Local)"
    $K delete deployment,service check-src $N --ignore-not-found --wait=true --timeout=90s >/dev/null 2>&1
    set -- $cl; c_me="${1:-}"; c_seen="${2:-}"; set -- $lo; l_me="${1:-}"; l_seen="${2:-}"
    [[ -n "$c_me" && "$c_seen" != "$c_me" && -n "$l_me" && "$l_seen" == "$l_me" ]] && echo source-ip-kept || echo "Cluster: client $c_me, pod saw $c_seen; Local: client $l_me, pod saw $l_seen" ;;
  alias-works)   # an ExternalName Service is a DNS alias: the lookup returns a CNAME to the name, and a TCP connection to the alias reaches the database
    $K delete service check-alias $N --ignore-not-found >/dev/null 2>&1
    cat <<Y | $K apply $N -f - >/dev/null 2>&1
apiVersion: v1
kind: Service
metadata: {name: check-alias, labels: {app.kubernetes.io/name: check-alias, app.kubernetes.io/part-of: instavote}}
spec: {type: ExternalName, externalName: db.instavote.svc.cluster.local}
Y
    cname=no; conn=no
    for _ in $(seq 1 10); do
      out="$($K run check-alias-dns $N --rm -i -q --restart=Never --image=$IMG -- nslookup check-alias.instavote.svc.cluster.local 2>&1)"
      case "$out" in *"canonical name = db.instavote.svc.cluster.local"*) cname=yes; break ;; esac
      sleep 2
    done
    for _ in $(seq 1 10); do
      $K run check-alias-tcp $N --rm -i -q --restart=Never --image=$IMG -- nc -z -w 3 check-alias 5432 >/dev/null 2>&1 && { conn=yes; break; }
      sleep 2
    done
    $K delete service check-alias $N --ignore-not-found >/dev/null 2>&1
    [[ "$cname" == yes && "$conn" == yes ]] && echo alias-works || echo "CNAME answered: $cname; connection to the alias: $conn" ;;
  no-demo-left)   # the lab and its optional sections leave none of their demo objects behind
    for _ in $(seq 1 45); do
      n="$($K get pod,deployment,service $N -o name 2>/dev/null | grep -E '/(check-|probe-|db-alias)' | wc -l | tr -d ' ')"
      [[ "$n" == 0 ]] && { echo clean; exit 0; }
      sleep 2
    done
    echo "$n demo objects left" ;;
  *) echo "usage: check.sh lb-address | lb-request | node-request | lb-vote-stored | source-ip-kept | alias-works | no-demo-left" >&2; exit 2 ;;
esac
