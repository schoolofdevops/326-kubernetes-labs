#!/usr/bin/env bash
# Helper of checks.json, optional.checks.json and broken/checks.json: the checks that need more than one command.
# Run it from the root of the repository.
# Usage: check.sh fixes | restarts-hold | ephemeral | cp | node-debug | copy-to
# Prints one word on success (ok) and something else otherwise.
# Exit codes: 0 ran (read the output), 2 wrong call.
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../versions.env"
K="kubectl --context kind-k8s-lab"
N="-n instavote"
ready() { $K wait --for=condition=Ready "pod/$1" $N --timeout="${2:-120s}" >/dev/null 2>&1; }
case "${1:-}" in
  fixes)            # the three solution files start Pods that become Ready
    for f in pod-vote-image pod-vote-crash pod-vote-restarts; do
      $K apply -f "$here/solution/$f.yaml" >/dev/null 2>&1 || { echo "cannot apply solution/$f.yaml (replace the Pod: kubectl replace --force -f ...)"; exit 0; }
    done
    for p in debug-image debug-crash debug-restarts; do ready "$p" || { echo "$p is not Ready"; exit 0; }; done
    echo ok ;;
  restarts-hold)    # with the right probe path the Pod runs longer than three probe periods without a restart
    $K apply -f "$here/solution/pod-vote-restarts.yaml" >/dev/null 2>&1 || { echo "cannot apply solution/pod-vote-restarts.yaml"; exit 0; }
    ready debug-restarts || { echo "not Ready"; exit 0; }
    sleep 25
    c="$($K get pod debug-restarts $N -o jsonpath='{.status.containerStatuses[0].restartCount}')"
    [[ "$c" == 0 ]] && echo ok || echo "restarts: $c" ;;
  ephemeral)        # an ephemeral container with its own tools shows the process of an image that has no shell
    $K apply -f "$here/supplied/pod-noshell.yaml" >/dev/null 2>&1; ready debug-noshell || { echo "debug-noshell is not Ready"; exit 0; }
    c="chk$RANDOM"
    $K debug debug-noshell $N --image="$DEBUG_IMAGE" --target=app -c "$c" -- ps >/dev/null 2>&1 || { echo "kubectl debug failed"; exit 0; }
    for _ in $(seq 1 30); do
      r="$($K get pod debug-noshell $N -o jsonpath="{.status.ephemeralContainerStatuses[?(@.name==\"$c\")].state.terminated.reason}")"
      [[ "$r" == Completed ]] && break; sleep 1
    done
    $K logs debug-noshell $N -c "$c" 2>&1 | grep -q pause && echo ok || echo "no pause process in: $($K logs debug-noshell $N -c "$c" 2>&1 | head -3)" ;;
  cp)               # kubectl cp copies a file out of the container worker of the Pod worker
    f="$(mktemp)"
    $K cp instavote/worker:/shared/worker.log -c worker "$f" >/dev/null 2>&1; [[ -s "$f" ]] && echo ok || echo "empty copy"; rm -f "$f" ;;
  node-debug)       # a debug Pod on a node reads the node's files under /host
    $K delete pods $N -l app.kubernetes.io/managed-by=kubectl-debug --ignore-not-found --wait=true >/dev/null 2>&1
    $K debug node/k8s-lab-worker $N --image="$DEBUG_IMAGE" -c nodedbg -- cat /host/etc/hostname >/dev/null 2>&1 || { echo "kubectl debug node failed"; exit 0; }
    p="$($K get pods $N -l app.kubernetes.io/managed-by=kubectl-debug -o jsonpath='{.items[0].metadata.name}')"
    $K wait --for=jsonpath='{.status.phase}'=Succeeded "pod/$p" $N --timeout=60s >/dev/null 2>&1
    o="$($K logs "$p" $N 2>&1)"; $K delete pod "$p" $N --wait=true >/dev/null 2>&1
    [[ "$o" == k8s-lab-worker ]] && echo ok || echo "got: $o" ;;
  copy-to)          # a copy of a web front end Pod with another image answers with the other version; the original does not change
    p="$($K get pods $N -l app.kubernetes.io/name=vote -o jsonpath='{.items[0].metadata.name}')"
    $K delete pod check-copy $N --ignore-not-found --wait=true >/dev/null 2>&1
    $K debug "$p" $N --copy-to=check-copy --container=vote --share-processes=false --set-image=vote=localhost:5001/instavote/vote:v2 >/dev/null 2>&1 || { echo "copy failed"; exit 0; }
    ready check-copy || { echo "copy not Ready"; $K delete pod check-copy $N --wait=true >/dev/null 2>&1; exit 0; }
    ip="$($K get pod check-copy $N -o jsonpath='{.status.podIP}')"
    for _ in $(seq 1 15); do   # the copy has no readiness probe: Ready only says the container started
      a="$($K exec worker -c worker $N -- wget -qO- "http://$ip:8080/version" 2>&1)"
      [[ "$a" == *version* ]] && break; sleep 2
    done
    b="$($K get pod "$p" $N -o jsonpath='{.spec.containers[0].image}')"
    $K delete pod check-copy $N --wait=true >/dev/null 2>&1
    [[ "$a" == *'"version":"v2"'* && "$b" == *:v3 ]] && echo ok || echo "copy answered: $a; original image: $b" ;;
  *) echo "usage: check.sh fixes | restarts-hold | ephemeral | cp | node-debug | copy-to" >&2; exit 2 ;;
esac
