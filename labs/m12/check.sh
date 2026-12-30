#!/usr/bin/env bash
# Helper of checks.json, optional.checks.json and broken/checks.json: the checks that need more than one command.
# Usage: check.sh inflight | shell-start-stops | restart-policies | conditions
# Prints one word on success (answered, fast, ok, ok) and something else otherwise.
# Exit codes: 0 ran (read the output), 2 wrong call.
set -uo pipefail
K="kubectl --context kind-k8s-lab"
N="-n instavote"
case "${1:-}" in
  inflight)   # a slow request that is on its way when its pod is deleted still gets its answer
    p="$($K get pods $N -l app.kubernetes.io/name=vote -o jsonpath='{.items[0].metadata.name}')"
    ip="$($K get pod "$p" $N -o jsonpath='{.status.podIP}')"
    f="$(mktemp)"
    $K exec worker -c worker $N -- wget -qO- -T 30 "http://$ip:8080/load?duration=6&intensity=1" > "$f" 2>&1 &
    w=$!; sleep 2
    $K delete pod "$p" $N --wait=false >/dev/null
    wait $w
    out="$(cat "$f")"; rm -f "$f"
    $K rollout status deployment/vote $N --timeout=3m >/dev/null 2>&1
    [[ "$out" == *duration_actual* ]] && echo answered || echo "cut off: $out" ;;
  shell-start-stops)   # deleting the Pod shell-start ends before its 15 second grace period
    $K get pod shell-start $N >/dev/null 2>&1 || { echo missing; exit 0; }
    s=$SECONDS; $K delete pod shell-start $N --wait=true >/dev/null; d=$((SECONDS - s))
    (( d < 10 )) && echo fast || echo "slow: $d seconds" ;;
  restart-policies)    # Never: Failed, no restart; OnFailure with exit 1: restarted; OnFailure with exit 0: Succeeded
    $K delete -f labs/m12/optional/pods-restart-policy.yaml --ignore-not-found >/dev/null
    $K apply -f labs/m12/optional/pods-restart-policy.yaml >/dev/null
    for _ in $(seq 1 40); do
      a="$($K get pod restart-never $N -o jsonpath='{.status.phase} {.status.containerStatuses[0].restartCount}')"
      b="$($K get pod restart-onfailure $N -o jsonpath='{.status.containerStatuses[0].restartCount}')"
      c="$($K get pod restart-onfailure-ok $N -o jsonpath='{.status.phase}')"
      [[ "$a" == "Failed 0" && "${b:-0}" -ge 1 && "$c" == Succeeded ]] && { echo ok; break; }
      sleep 2
    done
    [[ "$a" == "Failed 0" && "${b:-0}" -ge 1 && "$c" == Succeeded ]] || echo "got: $a | $b | $c"
    $K delete -f labs/m12/optional/pods-restart-policy.yaml --ignore-not-found >/dev/null ;;
  conditions)          # the Pod conditions reach Ready=True after the init container and the readiness probe
    $K delete pod conditions-demo $N --ignore-not-found --wait=true >/dev/null
    $K apply -f labs/m12/optional/pod-conditions.yaml >/dev/null
    $K wait --for=condition=Ready pod/conditions-demo $N --timeout=2m >/dev/null
    c="$($K get pod conditions-demo $N -o jsonpath='{range .status.conditions[*]}{.type}={.status} {end}')"
    $K delete pod conditions-demo $N --wait=true >/dev/null
    [[ "$c" == *Initialized=True* && "$c" == *ContainersReady=True* && "$c" == *Ready=True* ]] && echo ok || echo "$c" ;;
  *) echo "usage: check.sh inflight | shell-start-stops | restart-policies | conditions" >&2; exit 2 ;;
esac
