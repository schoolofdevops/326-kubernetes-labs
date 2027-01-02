#!/usr/bin/env bash
# Helper of checks.json and optional.checks.json: the checks that need more than one command. Each case changes the Deployment
# vote the way a rollout would, watches it, and puts it back to the application as module 17 starts (labs/app/checkpoints/m17),
# so it does not depend on what the walk left behind.
# Usage: check.sh rollout | stall | recreate
# Prints "ok" on success and a short reason otherwise.
# Exit codes: 0 ran (read the output), 2 wrong call.
set -uo pipefail
K="kubectl --context kind-k8s-lab"
N="-n instavote"
IMG=localhost:5001/instavote/vote
HERE=labs/app/checkpoints/m17/deployment-vote.yaml
SOL=labs/m16/solution/deployment-vote.yaml
field() { $K get deployment vote $N -o jsonpath="$1" 2>/dev/null; }
done_rollout() { $K rollout status deployment/vote $N --timeout=150s >/dev/null 2>&1; }
restore() {
  $K apply -f "$HERE" >/dev/null 2>&1; $K rollout status deployment/vote $N --timeout=150s >/dev/null 2>&1 || return 1
  # a pod that is still shutting down from an earlier rollout would change the counts: wait until none is left
  for _ in $(seq 1 90); do
    [[ "$($K get pods $N -l app.kubernetes.io/name=vote -o json | jq '[.items[] | select(.metadata.deletionTimestamp != null)] | length')" == 0 ]] && return 0; sleep 1
  done; return 1
}
# A rollout that reuses an old ReplicaSet copies that ReplicaSet's change-cause annotation back to the Deployment.
# If the Deployment had none when the check started, take away what the check's own rollouts put back.
CAUSE='{.metadata.annotations.kubernetes\.io/change-cause}'
had_cause="$(field "$CAUSE")"
trap '[[ -z "$had_cause" && -n "$(field "$CAUSE")" ]] && $K annotate deployment vote $N kubernetes.io/change-cause- >/dev/null 2>&1' EXIT
case "${1:-}" in
  rollout)  # surge 1 and unavailable 0: never fewer than 3 ready pods, never more than 4 pods; undo returns to the old image
    restore || { echo "not at the start state"; exit 0; }
    $K apply -f "$SOL" >/dev/null
    min=9; max=0
    for _ in $(seq 1 120); do
      row="$(field '{.status.replicas} {.status.readyReplicas}')"; t="${row% *}"; r="${row#* }"
      [[ "$t" =~ ^[0-9]+$ ]] && (( t > max )) && max=$t
      [[ "$r" =~ ^[0-9]+$ ]] || r=0
      (( r < min )) && min=$r
      [[ "$(field '{.status.updatedReplicas} {.status.readyReplicas} {.status.replicas}')" == "3 3 3" && "$(field '{.spec.template.spec.containers[0].image}')" == "$IMG:v4" ]] && break
      sleep 0.3
    done
    done_rollout || { echo "rollout to v4 did not finish"; restore; exit 0; }
    $K rollout undo deployment/vote $N >/dev/null 2>&1; done_rollout
    img="$(field '{.spec.template.spec.containers[0].image}')"
    restore
    [[ "$min" -ge 3 && "$max" -le 4 && "$img" == "$IMG:v3" ]] && echo ok || echo "min-ready=$min max-total=$max image-after-undo=$img" ;;
  stall)     # an image that cannot start leaves the three old pods serving; undo clears it
    restore || { echo "not at the start state"; exit 0; }
    $K set image deployment/vote vote=$IMG:v-nonexistent $N >/dev/null; sleep 25
    ready="$(field '{.status.readyReplicas}')"; upd="$(field '{.status.updatedReplicas}')"
    $K rollout undo deployment/vote $N >/dev/null 2>&1; done_rollout
    img="$(field '{.spec.template.spec.containers[0].image}')"
    restore
    [[ "$ready" == 3 && "$upd" == 1 && "$img" == "$IMG:v3" ]] && echo ok || echo "ready=$ready updated=$upd image-after-undo=$img" ;;
  recreate)  # Recreate removes every old pod before a new one starts: at some moment no pod is ready
    restore || { echo "not at the start state"; exit 0; }
    $K patch deployment vote $N -p '{"spec":{"strategy":{"type":"Recreate","rollingUpdate":null}}}' >/dev/null
    $K set image deployment/vote vote=$IMG:v5 $N >/dev/null
    zero=no
    for _ in $(seq 1 150); do
      r="$(field '{.status.readyReplicas}')"
      [[ -z "$r" || "$r" == 0 ]] && zero=yes
      [[ "$(field '{.status.updatedReplicas} {.status.readyReplicas} {.status.replicas}')" == "3 3 3" ]] && break
      sleep 0.3
    done
    restore
    [[ "$zero" == yes ]] && echo ok || echo "zero-ready-seen=$zero" ;;
  *) echo "usage: check.sh rollout | stall | recreate" >&2; exit 2 ;;
esac
