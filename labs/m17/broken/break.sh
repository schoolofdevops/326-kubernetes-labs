#!/usr/bin/env bash
# Puts a NoSchedule taint on the node k8s-lab-worker3 (as if the node were being kept free of new work) and restarts the agent pod
# that runs there.
# Usage: break.sh
# Exit codes: 0 applied, 1 the agent pod did not go away, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl; need_tool jq
require_context "$LAB_CLUSTER"
node="${LAB_CLUSTER}-worker3"
kubectl taint nodes "$node" lab.local/maintenance=true:NoSchedule --overwrite >/dev/null
kubectl delete pod -n instavote -l app.kubernetes.io/name=node-agent --field-selector "spec.nodeName=${node}" --wait=true >/dev/null
wait_for 60 "the agent pod on ${node} to stay away" bash -c "[[ \"\$(kubectl get daemonset node-agent -n instavote -o jsonpath='{.status.desiredNumberScheduled}')\" == \"\$(( \$(kubectl get nodes --no-headers | wc -l) - 1 ))\" ]]"
echo "fault applied"
