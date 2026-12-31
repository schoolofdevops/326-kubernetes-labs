#!/usr/bin/env bash
# Helper of checks.json, optional.checks.json and broken/checks.json: the checks that need more than one command or a wait.
# A case that needs a pod runs a throwaway pod of the DNS debug image under its own name (check-*), reads its log and deletes it. The output is captured
# first and then searched: a pipe from "kubectl run -i" into grep -q ends the pipeline early and leaves the pod behind (S150). A case NEVER prints a Secret value.
# Usage: check.sh names-resolve | resolv-nameserver | vote-stored | no-demo-left | corefile-default | stub-zone | repaired
# Prints one word on success and a short reason otherwise. Exit codes: 0 ran (read the output), 2 wrong call.
set -uo pipefail
K="kubectl --context kind-k8s-lab"
N="-n instavote"
IMG="registry.k8s.io/e2e-test-images/agnhost:2.68.0"
# run_once <name> <namespace> <shell command> [<overrides json>]: run the command in a throwaway pod and print its log.
run_once() {
  local n="$1" ns="$2" cmd="$3" ov="${4:-{\}}" ph="" _
  $K delete pod "$n" -n "$ns" --ignore-not-found --now >/dev/null 2>&1
  $K run "$n" -n "$ns" --restart=Never --image="$IMG" --overrides="$ov" --command -- sh -c "$cmd" >/dev/null 2>&1
  for _ in $(seq 1 60); do
    ph="$($K get pod "$n" -n "$ns" -o jsonpath='{.status.phase}' 2>/dev/null)"
    case "$ph" in Succeeded|Failed) break ;; esac
    sleep 2
  done
  $K logs "$n" -n "$ns" 2>&1
  $K delete pod "$n" -n "$ns" --ignore-not-found --now >/dev/null 2>&1
}
db_ip() { $K get service db $N -o jsonpath='{.spec.clusterIP}'; }
case "${1:-}" in
  names-resolve)   # the short, the namespace and the full name of the database Service give its ClusterIP, and an unknown name gives NXDOMAIN
    ip="$(db_ip)"; out=""
    for _ in 1 2 3; do
      out="$(run_once check-names instavote 'for n in db db.instavote db.instavote.svc db.instavote.svc.cluster.local; do dig +search +short $n | head -1; done | sort -u; dig +noall +comments nope.instavote.svc.cluster.local | grep -o "status: [A-Z]*"')"
      [[ "$out" == "$ip"$'\n'"status: NXDOMAIN" ]] && { echo resolved; exit 0; }
      sleep 3
    done
    echo "expected $ip then NXDOMAIN, got: $(echo "$out" | head -n 3 | tr '\n' ' ')" ;;
  vote-stored)   # a vote sent to the Service name vote is stored through the Service names redis and db
    id="check-$RANDOM$RANDOM"; ok=no
    for _ in $(seq 1 10); do
      out="$(run_once check-vote instavote "wget -qO- -T 10 --header 'Content-Type: application/json' --header 'X-Voter-ID: $id' --post-data '{\"choice\":\"cats\"}' http://vote/vote && echo sent")"
      case "$out" in *sent*) ok=yes; break ;; esac
      sleep 2
    done
    [[ $ok == yes ]] || { echo "the vote was not accepted"; exit 0; }
    for _ in $(seq 1 30); do
      n="$($K exec deploy/db $N -- sh -c "psql -U \"\$POSTGRES_USER\" -d votes -tA -c \"select count(*) from votes where voter_id='$id'\"" 2>/dev/null)"
      [[ "$n" == 1 ]] && { echo stored; exit 0; }
      sleep 1
    done
    echo "the vote did not reach the table" ;;
  no-demo-left)   # no debug pod, demo pod, staging namespace or DNS server of the lab is left
    left="$($K get pods,services $N -o name 2>/dev/null | grep -E 'dnsutils|dnspolicy|check-|ndots' | tr '\n' ' ')"
    $K get namespace instavote-staging >/dev/null 2>&1 && left="$left namespace/instavote-staging"
    left="$left$($K get deployment corp-dns -n kube-system -o name 2>/dev/null)"
    [[ -z "${left// /}" ]] && echo clean || echo "left: $left" ;;
  corefile-default)   # CoreDNS has two ready pods and the default Corefile
    here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    ready="$($K get deployment coredns -n kube-system -o jsonpath='{.status.readyReplicas}')"
    if [[ "$($K get configmap coredns -n kube-system -o jsonpath='{.data.Corefile}')" == "$(cat "$here/optional/Corefile.default")" && "$ready" == 2 ]]; then echo default; else echo "ready=$ready or the Corefile differs from labs/m27/optional/Corefile.default"; fi ;;
  resolv-nameserver)   # the name server in a pod's resolv.conf is the ClusterIP of the Service kube-dns
    want="$($K get service kube-dns -n kube-system -o jsonpath='{.spec.clusterIP}')"
    got="$(run_once check-resolv instavote "sed -n 's/^nameserver //p' /etc/resolv.conf")"
    [[ -n "$want" && "$got" == "$want" ]] && echo matches || echo "kube-dns is '$want', the pod got '$got'" ;;
  stub-zone)   # a name in the made-up zone corp.lab is answered by the lab's own DNS server through the cluster DNS
    out="$(run_once check-stub instavote 'dig +short intranet.corp.lab')"
    [[ "$out" == 10.20.30.40 ]] && echo answered || echo "got: $(echo "$out" | head -n 2 | tr '\n' ' ')" ;;
  repaired)   # the pod dnsutils-broken answers a lookup of db through the name server it was given
    out=""
    for _ in 1 2 3; do
      out="$($K exec dnsutils-broken $N -- dig +search +short +time=2 +tries=1 db 2>&1)"
      [[ "$out" == "$(db_ip)" ]] && { echo resolved; exit 0; }
      sleep 2
    done
    echo "no answer: $(echo "$out" | head -n 1)" ;;
  *) echo "usage: check.sh names-resolve|resolv-nameserver|vote-stored|no-demo-left|corefile-default|stub-zone|repaired" >&2; exit 2 ;;
esac
