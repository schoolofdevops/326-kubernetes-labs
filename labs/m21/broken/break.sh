#!/usr/bin/env bash
# Applies the Deployment vote from labs/m21/broken/deployment-vote.yaml, which asks the ConfigMap vote-config for a key that does not
# exist, and waits until the new pod is stuck. Nothing in the output names the fault: the old pods keep serving.
# Usage: break.sh
# Exit codes: 0 applied and the new pod is stuck, 1 it did not get stuck within the time, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl
require_context "$LAB_CLUSTER"
kubectl apply -f "$here/deployment-vote.yaml" >/dev/null
stuck() { [[ "$(kubectl get pods -n instavote -l app.kubernetes.io/name=vote -o jsonpath='{.items[*].status.containerStatuses[*].state.waiting.reason}')" == *CreateContainerConfigError* ]]; }
wait_for 90 "a new vote pod to be stuck" stuck
echo "fault applied"
