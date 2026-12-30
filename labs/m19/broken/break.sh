#!/usr/bin/env bash
# Creates the table batch_log without a key, then runs the Job tally-append from labs/m19/broken/job-tally-append.yaml and waits for it
# to finish. The Job ends Complete; it prints nothing that names the fault.
# Usage: break.sh
# Exit codes: 0 applied, 1 the Job did not complete within the time, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl
require_context "$LAB_CLUSTER"
kubectl delete job tally-append -n instavote --ignore-not-found >/dev/null
kubectl exec -n instavote deploy/db -- psql -q -U "$LAB_DB_USER" -d "$LAB_DB_NAME" </dev/null -c "SET client_min_messages = warning" -c "DROP TABLE IF EXISTS batch_log" -c "CREATE TABLE batch_log (partition integer NOT NULL, pod text NOT NULL, written_at timestamptz NOT NULL DEFAULT now())"
kubectl apply -f "$here/job-tally-append.yaml" >/dev/null
kubectl wait --for=condition=Complete job/tally-append -n instavote --timeout=150s >/dev/null || die 1 "the Job tally-append did not complete within 150 seconds"
echo "fault applied"
