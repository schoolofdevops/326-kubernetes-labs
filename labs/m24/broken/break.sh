#!/usr/bin/env bash
# Plays a change that someone made behind the files: it patches the ConfigMap vote-config so that REDIS_HOST names a queue that does not
# exist (redis-old), and then scales the Deployment vote from three to four pods, as a team does before a busy hour. The three running
# pods keep working on the old value; the new pod takes the new one. It waits until that pod is running but not ready. Nothing in the
# output names the fault.
# Usage: break.sh
# Exit codes: 0 applied and the new pod is not ready, 1 it was ready or did not start within the time, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl; need_tool jq "needed to find the pod that is not ready"
require_context "$LAB_CLUSTER"
kubectl patch configmap vote-config -n instavote -p '{"data":{"REDIS_HOST":"redis-old"}}' >/dev/null
kubectl scale deployment/vote -n instavote --replicas=4 >/dev/null
unready() {
  [[ "$(kubectl get pods -n instavote -l app.kubernetes.io/name=vote -o json |
    jq '[.items[] | select(.metadata.deletionTimestamp == null and .status.phase == "Running") | select(all(.status.conditions[]?; .type != "Ready" or .status != "True"))] | length')" -ge 1 ]]
}
wait_for 120 "the new vote pod to run without being ready" unready
echo "fault applied"
