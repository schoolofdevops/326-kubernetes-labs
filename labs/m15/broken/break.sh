#!/usr/bin/env bash
# Applies the ReplicaSet vote-guard and writes labs/m15/work-vote-guard.yaml, the copy the learner edits.
# Usage: break.sh
# Exit codes: 0 applied, 1 the pods did not start, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl
require_context "$LAB_CLUSTER"
cp "$here/replicaset-vote-guard.yaml" "$here/../work-vote-guard.yaml"
kubectl apply -f "$here/replicaset-vote-guard.yaml" >/dev/null
wait_for 60 "the ReplicaSet to report ready pods" kubectl wait --for=jsonpath='{.status.readyReplicas}'=2 replicaset/vote-guard -n instavote --timeout=5s
echo "fault applied"
