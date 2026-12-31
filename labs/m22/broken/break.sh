#!/usr/bin/env bash
# Applies the Deployment vote-private from labs/m22/broken/deployment-vote-private.yaml, which pulls its image from the private
# registry and names no pull secret, and waits until its new pod is stuck pulling. Nothing in the output names the fault: the
# old pod keeps serving.
# Usage: break.sh
# Exit codes: 0 applied and the new pod is stuck, 1 it did not get stuck within the time, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl
require_context "$LAB_CLUSTER"
kubectl apply -f "$here/deployment-vote-private.yaml" >/dev/null
stuck() { [[ "$(kubectl get pods -n instavote -l app.kubernetes.io/name=vote-private -o jsonpath='{.items[*].status.containerStatuses[*].state.waiting.reason}')" == *ImagePull* ]]; }
wait_for 90 "a new vote-private pod to be stuck pulling its image" stuck
echo "fault applied"
