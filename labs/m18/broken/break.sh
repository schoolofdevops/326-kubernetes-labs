#!/usr/bin/env bash
# Starts the Job db-index from labs/m18/broken/job-db-index.yaml and waits until the Job has given up (it fails by itself after its
# retries). It prints nothing that names the fault.
# Usage: break.sh
# Exit codes: 0 applied, 1 the Job did not fail within the time, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl
require_context "$LAB_CLUSTER"
kubectl delete job db-index -n instavote --ignore-not-found >/dev/null
kubectl apply -f "$here/job-db-index.yaml" >/dev/null
kubectl wait --for=condition=Failed job/db-index -n instavote --timeout=150s >/dev/null || die 1 "the Job db-index did not fail within 150 seconds"
echo "fault applied"
