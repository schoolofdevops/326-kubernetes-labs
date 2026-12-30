#!/usr/bin/env bash
# Applies the CronJob report from labs/m20/broken/cronjob-report.yaml (every minute, a run that lasts 240 seconds, the default policy
# Allow) and waits until three runs are active at the same time. Nothing prints an error: the CronJob is healthy and the runs pile up.
# Usage: break.sh
# Exit codes: 0 applied and the runs piled up, 1 they did not pile up within the time, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl
require_context "$LAB_CLUSTER"
kubectl delete cronjob report -n instavote --ignore-not-found >/dev/null
kubectl apply -f "$here/cronjob-report.yaml" >/dev/null
three_active() { [[ "$(kubectl get cronjob report -n instavote -o jsonpath='{.status.active[*].name}' | wc -w | tr -d ' ')" -ge 3 ]]; }
wait_for 240 "three runs of the CronJob report to be active at once" three_active
# The third run is created a moment before its pod runs the query: wait for all three, then give the sessions a moment to start.
three_running() { [[ "$(kubectl get pods -n instavote -l app.kubernetes.io/name=report --field-selector=status.phase=Running -o name | wc -l | tr -d ' ')" -ge 3 ]]; }
wait_for 60 "three pods of the CronJob report to be running" three_running
sleep 3
echo "fault applied"
