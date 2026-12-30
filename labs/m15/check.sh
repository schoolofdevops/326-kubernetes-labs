#!/usr/bin/env bash
# Helper of checks.json and optional.checks.json: the checks that need more than one command. Each case builds what it needs
# from the solution files, and removes it again, so it does not depend on what the walk left behind.
# Usage: check.sh reconcile | orphan | adopt-bare
# Prints "ok" on success and a short reason otherwise.
# Exit codes: 0 ran (read the output), 2 wrong call.
set -uo pipefail
K="kubectl --context kind-k8s-lab"
N="-n instavote"
L="-l app.kubernetes.io/name=vote-demo"
RS=labs/m15/solution/replicaset-vote-demo.yaml
ready() { $K get rs vote-demo $N -o jsonpath='{.status.readyReplicas}' 2>/dev/null; }
wait_ready() { for _ in $(seq 1 60); do [[ "$(ready)" == "$1" ]] && return 0; sleep 1; done; return 1; }
clean() { $K delete rs vote-demo $N --ignore-not-found >/dev/null 2>&1; $K delete pod $L $N --ignore-not-found --wait=true >/dev/null 2>&1; $K delete pod vote-bare $N --ignore-not-found --wait=true >/dev/null 2>&1; }
case "${1:-}" in
  reconcile)   # a deleted pod is replaced, a relabelled pod is released and replaced, a pod labelled back is acquired and a surplus pod goes
    clean; $K apply -f $RS >/dev/null; wait_ready 3 || { echo "not 3 ready"; clean; exit 0; }
    p="$($K get pods $N $L -o jsonpath='{.items[0].metadata.name}')"
    $K delete pod "$p" $N --wait=false >/dev/null; sleep 3
    wait_ready 3 || { echo "no replacement"; clean; exit 0; }
    q="$($K get pods $N $L -o jsonpath='{.items[0].metadata.name}')"
    $K label pod "$q" $N app.kubernetes.io/name=vote-demo-out --overwrite >/dev/null; sleep 3
    o="$($K get pod "$q" $N -o jsonpath='{.metadata.ownerReferences}')"
    n="$($K get pods $N $L -o name | wc -l | tr -d ' ')"
    $K label pod "$q" $N app.kubernetes.io/name=vote-demo --overwrite >/dev/null; sleep 3
    m="$($K get pods $N $L -o jsonpath='{range .items[*]}{.metadata.ownerReferences[0].name}{"\n"}{end}' | grep -c '^vote-demo$')"
    r="$($K get pod "$q" $N -o jsonpath='{.metadata.ownerReferences[0].name}' 2>/dev/null)"
    clean
    [[ -z "$o" && "$n" == 3 && "$m" == 3 ]] && echo ok || echo "released owner='$o' pods=$n owned-after=$m back=$r" ;;
  orphan)      # deleting the ReplicaSet with --cascade=orphan leaves its pods running with no owner
    clean; $K apply -f $RS >/dev/null; wait_ready 3 || { echo "not 3 ready"; clean; exit 0; }
    $K delete rs vote-demo $N --cascade=orphan >/dev/null; sleep 3
    n="$($K get pods $N $L -o name | wc -l | tr -d ' ')"
    o="$($K get pods $N $L -o jsonpath='{range .items[*]}{.metadata.ownerReferences}{end}')"
    clean
    [[ "$n" == 3 && -z "$o" ]] && echo ok || echo "pods=$n owners='$o'" ;;
  adopt-bare)  # a bare pod with matching labels is acquired and then removed, because the ReplicaSet is over its count
    clean; $K apply -f $RS >/dev/null; wait_ready 3 || { echo "not 3 ready"; clean; exit 0; }
    $K apply -f labs/m15/optional/pod-vote-bare.yaml >/dev/null
    gone=no; for _ in $(seq 1 40); do $K get pod vote-bare $N >/dev/null 2>&1 || { gone=yes; break; }; sleep 1; done
    ev="$($K get events $N --field-selector involvedObject.name=vote-demo,reason=SuccessfulDelete -o jsonpath='{.items[*].message}')"
    clean
    [[ "$gone" == yes && "$ev" == *vote-bare* ]] && echo ok || echo "gone=$gone events='$ev'" ;;
  *) echo "usage: check.sh reconcile | orphan | adopt-bare" >&2; exit 2 ;;
esac
