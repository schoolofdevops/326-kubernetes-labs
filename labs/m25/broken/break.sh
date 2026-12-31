#!/usr/bin/env bash
# Writes the working manifest labs/m25/work-service-vote.yaml (a copy of the finished Service with one line edited: the port the
# Service sends traffic to, targetPort, is the Service's own port 80 instead of the container's 8080, the way a copied manifest or a
# rushed review can leave it) and applies it to the namespace instavote. The pods are untouched and stay ready. It waits until the
# EndpointSlice of the Service shows the new port. Nothing in the output names the fault.
# Usage: break.sh
# Exit codes: 0 applied, 1 the slice did not follow within the time, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl; need_tool jq "needed to read the EndpointSlice"
require_context "$LAB_CLUSTER"
sed 's/targetPort: 8080$/targetPort: 80/' "$here/../solution/service-vote.yaml" > "$here/../work-service-vote.yaml"
kubectl apply -f "$here/../work-service-vote.yaml" >/dev/null
slice_port_is_80() {
  [[ "$(kubectl get endpointslices -n instavote -l kubernetes.io/service-name=vote -o json | jq -r '[.items[].ports[]?.port] | unique | join(",")')" == 80 ]]
}
wait_for 120 "the EndpointSlice of vote to show the new port" slice_port_is_80
echo "fault applied"
