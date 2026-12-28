#!/usr/bin/env bash
# Writes the working manifest labs/m10/work-pod-worker.yaml (a copy of the finished Pod whose init container waits for a host
# name that does not exist, the way a copied line from another project would) and replaces the Pod worker with it.
# Usage: break.sh
# Exit codes: 0 applied, 1 could not apply, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl
require_context "$LAB_CLUSTER"
sed 's/nc -z -w 2 db 5432/nc -z -w 2 database 5432/; s/waiting for db:5432/waiting for database:5432/' "$here/../solution/pod-worker.yaml" > "$here/../work-pod-worker.yaml"
kubectl replace --force -f "$here/../work-pod-worker.yaml" >/dev/null
