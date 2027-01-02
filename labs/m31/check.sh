#!/usr/bin/env bash
# Helper of checks.json, optional.checks.json and broken/checks.json: the checks that need more than one command. It reads the cluster only
# (never a file the page edits). It never prints a Secret value. Output is captured into a variable first and then searched (S150).
# Usage: check.sh declared | qos | vote-storage | ready | no-pending | demos-gone | proof | requests-sane
# Prints one word on success and a short reason otherwise. Exit codes: 0 ran (read the output), 2 wrong call.
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
K="kubectl --context kind-k8s-lab"
N="-n instavote"
APP="app.kubernetes.io/part-of=instavote"
case "${1:-}" in
  declared)   # every container, init container and native sidecar of the application's pods has a cpu and memory request and limit
    bad="$($K get pods $N -l "$APP" -o json 2>/dev/null | jq -r '[.items[] | select(.metadata.deletionTimestamp == null) | .metadata.name as $p | ((.spec.containers // []) + (.spec.initContainers // []))[] | select((.resources.requests.cpu // "") == "" or (.resources.requests.memory // "") == "" or (.resources.limits.cpu // "") == "" or (.resources.limits.memory // "") == "") | $p + "/" + .name] | join(" ")')"
    n="$($K get pods $N -l "$APP" -o json 2>/dev/null | jq -r '[.items[] | select(.metadata.deletionTimestamp == null)] | length')"
    [ -z "$bad" ] && [ "$n" -ge 7 ] && echo declared || echo "pods: $n, without a full declaration: ${bad:-none}" ;;
  qos)   # the database is Guaranteed, the other four services are Burstable
    got="$($K get pods $N -l "$APP" -o json 2>/dev/null | jq -r '[.items[] | select(.metadata.deletionTimestamp == null) | (.metadata.labels["app.kubernetes.io/name"] + "=" + .status.qosClass)] | unique | join(" ")')"
    [ "$got" = "db=Guaranteed redis=Burstable result=Burstable vote=Burstable worker=Burstable" ] && echo classes || echo "got: $got" ;;
  vote-storage)   # the web front end asks for and is limited in ephemeral storage
    r="$($K get deployment vote $N -o jsonpath='{.spec.template.spec.containers[0].resources.requests.ephemeral-storage}' 2>/dev/null)"
    l="$($K get deployment vote $N -o jsonpath='{.spec.template.spec.containers[0].resources.limits.ephemeral-storage}' 2>/dev/null)"
    [ -n "$r" ] && [ -n "$l" ] && echo storage || echo "request: '$r', limit: '$l'" ;;
  ready)   # all five Deployments are available and the web front end has its three pods
    bad="$($K get deployments $N -o json 2>/dev/null | jq -r '[.items[] | select((.status.readyReplicas // 0) != .spec.replicas or (.status.updatedReplicas // 0) != .spec.replicas) | .metadata.name] | join(" ")')"
    n="$($K get deployments $N -o name 2>/dev/null | wc -l | tr -d ' ')"
    v="$($K get deployment vote $N -o jsonpath='{.status.readyReplicas}' 2>/dev/null)"
    [ -z "$bad" ] && [ "$n" = 5 ] && [ "$v" = 3 ] && echo ready || echo "deployments: $n, not ready: ${bad:-none}, vote ready: '$v'" ;;
  no-pending)   # no pod of the namespace waits for a node
    p="$($K get pods $N --field-selector=status.phase=Pending -o name 2>/dev/null | tr '\n' ' ')"
    [ -z "$p" ] && echo none || echo "pending: $p" ;;
  demos-gone)   # the throwaway pods of the lab are removed
    d="$($K get pods $N -l lab.module=m31 -o name 2>/dev/null | tr '\n' ' ')"
    [ -z "$d" ] && echo gone || echo "left: $d" ;;
  requests-sane)   # the web front end's CPU request is below what one node offers (the fault of the break-and-fix section asks for more)
    c="$($K get deployment vote $N -o jsonpath='{.spec.template.spec.containers[0].resources.requests.cpu}' 2>/dev/null)"
    case "$c" in *m) [ "${c%m}" -le 1000 ] && echo sane || echo "cpu request: $c" ;; "") echo "no cpu request" ;; *) [ "$c" -le 1 ] && echo sane || echo "cpu request: $c" ;; esac ;;
  proof)   # one vote through the web front end is counted by the results page (both reached through kubectl port-forward; the pids are recorded and stopped)
    $K port-forward $N service/vote 18081:80 >/dev/null 2>&1 & p1=$!
    $K port-forward $N service/result 18082:80 >/dev/null 2>&1 & p2=$!
    sleep 3
    out="$(bash -c ". '$here/../tools/lib.sh'; cast_and_count http://127.0.0.1:18081 http://127.0.0.1:18082 20" 2>&1)"
    kill "$p1" "$p2" 2>/dev/null; wait "$p1" "$p2" 2>/dev/null
    case "$out" in *"count=1") echo counted ;; *) echo "not counted: $(echo "$out" | tail -n 1)" ;; esac ;;
  *) echo "usage: check.sh declared|qos|vote-storage|ready|no-pending|demos-gone|proof|requests-sane" >&2; exit 2 ;;
esac
