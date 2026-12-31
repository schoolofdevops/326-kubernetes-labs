#!/usr/bin/env bash
# Helper of checks.json, optional.checks.json and broken/checks.json: the checks that need more than one command or a wait.
# Every case that creates something creates it under its own name (check-*) and removes it again, so no case depends on the order of the
# walk. A case that waits waits with a bounded loop (90 seconds or more). A case NEVER prints a Secret value or a token. The checks of
# this module read no Secret at all.
# Usage: check.sh slices-follow-pods | chain | request <service> | readiness-leaves-slice | named-port-follows | not-ready-published | no-demo-left
# Prints one word on success and a short reason otherwise. Exit codes: 0 ran (read the output), 2 wrong call.
set -uo pipefail
K="kubectl --context kind-k8s-lab"
N="-n instavote"
IMG="busybox:1.37.0"
client() { $K exec worker -c worker $N -- "$@"; }
# slice_ready <service>: addresses of the ready endpoints of the Service's EndpointSlices, sorted, one per line
slice_ready() { $K get endpointslices $N -l kubernetes.io/service-name="$1" -o json | jq -r '.items[].endpoints[]? | select(.conditions.ready == true) | .addresses[0]' | sort; }
# slice_state <service>: "<ready count>/<endpoint count>" over all slices of the Service
slice_state() { $K get endpointslices $N -l kubernetes.io/service-name="$1" -o json | jq -r '[.items[].endpoints[]?] | "\([.[] | select(.conditions.ready == true)] | length)/\(length)"'; }
# pod_ips <app name>: pod IPs of the Ready, not terminating pods with that name label, sorted
pod_ips() { $K get pods $N -l app.kubernetes.io/name="$1" -o json | jq -r '.items[] | select(.metadata.deletionTimestamp == null and (.status.conditions // [] | any(.type == "Ready" and .status == "True"))) | .status.podIP' | sort; }
meta() { echo "labels: {app.kubernetes.io/name: $1, app.kubernetes.io/part-of: instavote}"; }
# demo <name> <port> <probe: exec|tcp|never>: a Deployment of three busybox web servers and a Service with a named targetPort
demo() {
  local name="$1" port="$2" probe="${3:-exec}" rp
  case "$probe" in
    exec) rp='readinessProbe: {exec: {command: [cat, /tmp/ready]}, periodSeconds: 2, failureThreshold: 1}' ;;
    never) rp='readinessProbe: {exec: {command: [cat, /tmp/never]}, periodSeconds: 2, failureThreshold: 1}' ;;
    *) rp='readinessProbe: {tcpSocket: {port: http}, periodSeconds: 2}' ;;
  esac
  cat <<Y | $K apply $N -f - >/dev/null 2>&1
apiVersion: apps/v1
kind: Deployment
metadata: {name: $name, $(meta "$name")}
spec:
  replicas: ${REPLICAS:-3}
  selector: {matchLabels: {app.kubernetes.io/name: $name}}
  template:
    metadata: {$(meta "$name")}
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: web
          image: $IMG
          command: [sh, -c, 'mkdir -p /www; echo "\$HOSTNAME" > /www/index.html; touch /tmp/ready; exec httpd -f -p $port -h /www']
          ports: [{name: http, containerPort: $port}]
          $rp
Y
}
svc() {   # svc <name> <targetPort> [extra spec line]
  cat <<Y | $K apply $N -f - >/dev/null 2>&1
apiVersion: v1
kind: Service
metadata: {name: $1, $(meta "$1")}
spec:
  ${3:-}
  selector: {app.kubernetes.io/name: ${SEL:-$1}}
  ports: [{port: 80, targetPort: $2}]
Y
}
cleanup() { $K delete deployment,service -l app.kubernetes.io/part-of=instavote,app.kubernetes.io/name="$1" $N --ignore-not-found --wait=true --timeout=90s >/dev/null 2>&1; }
case "${1:-}" in
  slices-follow-pods)   # for the queue, the database and the web front end: the ready addresses of the EndpointSlice are the IPs of the Ready pods
    bad=""
    for s in redis db vote; do
      ok=no
      for _ in $(seq 1 30); do
        a="$(slice_ready $s)"; b="$(pod_ips $s)"
        [[ -n "$a" && "$a" == "$b" ]] && { ok=yes; break; }
        sleep 3
      done
      [[ $ok == yes ]] || bad="$bad $s (slice: $(echo $a | tr '\n' ' '); pods: $(echo $b | tr '\n' ' '));"
    done
    [[ -z "$bad" ]] && echo slices-follow-pods || echo "not equal:$bad" ;;
  chain)   # a vote sent to the Service vote reaches the table votes
    id="check-$RANDOM$RANDOM"
    ok=no
    for _ in $(seq 1 10); do   # a new Service may refuse for a second (S44)
      client wget -qO- -T 10 --header 'Content-Type: application/json' --header "X-Voter-ID: $id" --post-data '{"choice":"cats"}' http://vote/vote >/dev/null 2>&1 && { ok=yes; break; }
      sleep 2
    done
    [[ $ok == yes ]] || { echo "the vote was not accepted"; exit 0; }
    for _ in $(seq 1 30); do
      n="$($K exec deploy/db $N -- sh -c "psql -U \"\$POSTGRES_USER\" -d votes -tA -c \"select count(*) from votes where voter_id='$id'\"" 2>/dev/null)"
      [[ "$n" == 1 ]] && { echo stored; exit 0; }
      sleep 1
    done
    echo "the vote did not reach the table" ;;
  request)   # a request through the Service name is answered (retries for 30 seconds)
    for _ in $(seq 1 15); do
      out="$(client wget -qO- -T 5 "http://$2/version" 2>&1)" && { echo answered; exit 0; }
      sleep 2
    done
    echo "no answer from $2: $out" | head -n 2 ;;
  readiness-leaves-slice)   # a pod that fails its readiness probe leaves the EndpointSlice as ready=false, keeps running, and returns
    cleanup check-ready
    demo check-ready 8080 exec; svc check-ready http
    $K rollout status deployment/check-ready $N --timeout=120s >/dev/null 2>&1
    p="$($K get pods $N -l app.kubernetes.io/name=check-ready -o jsonpath='{.items[0].metadata.name}')"
    before="$(slice_state check-ready)"
    $K exec "$p" $N -- rm /tmp/ready >/dev/null 2>&1
    during=""
    for _ in $(seq 1 45); do during="$(slice_state check-ready)"; [[ "$during" == 2/3 ]] && break; sleep 2; done
    phase="$($K get pod "$p" $N -o jsonpath='{.status.phase}|{.status.containerStatuses[0].restartCount}')"
    $K exec "$p" $N -- touch /tmp/ready >/dev/null 2>&1
    after=""
    for _ in $(seq 1 45); do after="$(slice_state check-ready)"; [[ "$after" == 3/3 ]] && break; sleep 2; done
    cleanup check-ready
    [[ "$before" == 3/3 && "$during" == 2/3 && "$phase" == "Running|0" && "$after" == 3/3 ]] && echo readiness-leaves-slice || echo "before $before, during $during, pod $phase, after $after" ;;
  named-port-follows)   # a Service whose targetPort is a name follows a changed container port; a numeric targetPort does not
    cleanup check-named; cleanup check-number
    demo check-named 8080 tcp; svc check-named http; SEL=check-named svc check-number 8080
    $K rollout status deployment/check-named $N --timeout=120s >/dev/null 2>&1
    demo check-named 9090 tcp
    $K rollout status deployment/check-named $N --timeout=120s >/dev/null 2>&1
    named="no"; number="answered"
    for _ in $(seq 1 20); do client wget -qO- -T 5 http://check-named/ >/dev/null 2>&1 && { named=yes; break; }; sleep 2; done
    for _ in $(seq 1 30); do client wget -qO- -T 5 http://check-number/ >/dev/null 2>&1 || { number=refused; break; }; sleep 2; done   # an old pod can answer for a moment
    cleanup check-named; cleanup check-number
    [[ "$named" == yes && "$number" == refused ]] && echo named-port-follows || echo "named targetPort answered: $named; numeric targetPort: $number" ;;
  not-ready-published)   # publishNotReadyAddresses puts a not-ready pod in the slice as ready=true; a plain Service marks it ready=false
    cleanup check-never; cleanup check-never-all
    REPLICAS=1 demo check-never 8080 never; svc check-never http; SEL=check-never svc check-never-all http 'publishNotReadyAddresses: true'
    plain=""; pub=""
    for _ in $(seq 1 30); do
      plain="$($K get endpointslices $N -l kubernetes.io/service-name=check-never -o json | jq -r '[.items[].endpoints[]? | "\(.conditions.ready)/\(.conditions.serving)"] | join(",")')"
      pub="$($K get endpointslices $N -l kubernetes.io/service-name=check-never-all -o json | jq -r '[.items[].endpoints[]? | "\(.conditions.ready)/\(.conditions.serving)"] | join(",")')"
      [[ -n "$plain" && -n "$pub" ]] && break
      sleep 2
    done
    cleanup check-never; cleanup check-never-all
    [[ "$plain" == "false/false" && "$pub" == "true/false" ]] && echo not-ready-published || echo "plain Service: $plain; publishNotReadyAddresses: $pub" ;;
  no-demo-left)   # the lab and its optional sections leave none of their demo objects behind
    for _ in $(seq 1 45); do
      n="$($K get pod,deployment,service $N -o name 2>/dev/null | grep -E '/(check-|probe-|named-demo|number-demo)' | wc -l | tr -d ' ')"
      [[ "$n" == 0 ]] && { echo clean; exit 0; }
      sleep 2
    done
    echo "$n demo objects left" ;;
  *) echo "usage: check.sh slices-follow-pods | chain | request <service> | readiness-leaves-slice | named-port-follows | not-ready-published | no-demo-left" >&2; exit 2 ;;
esac
