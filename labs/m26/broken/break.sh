#!/usr/bin/env bash
# Writes the working manifest labs/m26/work-service-vote-nodeport.yaml (a copy of the finished NodePort Service with one line edited: the node
# port is 30081, a valid port that kind does not map to your machine) and applies it to the namespace instavote. The pods and the Service stay
# healthy; only the way in from your machine stops. It waits until the Service shows the new node port. Nothing in the output names the fault.
# Usage: break.sh
# Exit codes: 0 applied, 1 the Service did not show the new port in time, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl
require_context "$LAB_CLUSTER"
sed 's/nodePort: 30080$/nodePort: 30081/' "$here/../solution/service-vote-nodeport.yaml" > "$here/../work-service-vote-nodeport.yaml"
kubectl apply -f "$here/../work-service-vote-nodeport.yaml" >/dev/null
port_is_30081() { [[ "$(kubectl get service vote-nodeport -n instavote -o jsonpath='{.spec.ports[0].nodePort}')" == 30081 ]]; }
wait_for 60 "the Service to show the new node port" port_is_30081
echo "fault applied"
