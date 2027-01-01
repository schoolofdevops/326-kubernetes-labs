#!/usr/bin/env bash
# Writes labs/m28/work-service-db.yaml (a copy of the database Service with another name), applies it, deletes the Service db and deletes the worker's pod so that its
# replacement starts after the change, and waits until the replacement is held in its init container wait-for-db. Nothing in the output names the fault.
# Usage: break.sh
# Exit codes: 0 applied, 1 the replacement pod did not reach its init container in time, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl
require_context "$LAB_CLUSTER"
sed -e 's/^  name: db$/  name: database/' "$here/../../app/checkpoints/m28/service-db.yaml" > "$here/../work-service-db.yaml"
kubectl apply -f "$here/../work-service-db.yaml" >/dev/null
kubectl delete service db -n instavote >/dev/null
kubectl delete pods -n instavote -l app.kubernetes.io/name=worker --wait=false >/dev/null
# Wait until the old pod is gone and the new one is waiting in its init container wait-for-db (it cannot pass while the name db does not exist).
wait_for 90 "the new worker pod to wait in wait-for-db" bash -c '[[ "$(kubectl get pods -n instavote -l app.kubernetes.io/name=worker -o json | jq -r "[.items[] | select(.status.initContainerStatuses[]? | select(.name == \"wait-for-db\" and .state.running != null))] | length")" == 1 && "$(kubectl get pods -n instavote -l app.kubernetes.io/name=worker -o name | wc -l | tr -d " ")" == 1 ]]'
echo "change applied"
