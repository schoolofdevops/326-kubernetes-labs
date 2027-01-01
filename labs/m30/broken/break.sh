#!/usr/bin/env bash
# The fault of the break-and-fix section: deletes the CustomResourceDefinition of the type Cluster (clusters.postgresql.cnpg.io) while the custom resource
# votes-db exists, and waits until the pods, volume claims, Services and Secrets of that database are gone. Nothing in the output names the fault.
# Usage: break.sh
# Exit codes: 0 applied, 1 the objects were not removed in time, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl
require_context "$LAB_CLUSTER"
kubectl delete crd clusters.postgresql.cnpg.io --wait=true --timeout=2m >/dev/null
wait_for 180 "the database's pods and volume claims to go away" bash -c '[[ -z "$(kubectl get pods,pvc -n instavote -l cnpg.io/cluster=votes-db -o name)" ]]'
echo "change applied"
