#!/usr/bin/env bash
# Rolls out the web front end image v-bad (a release whose readiness check always fails) with a 30 second progress deadline.
# Usage: break.sh
# Exit codes: 0 applied, 1 the new pod did not start, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl
require_context "$LAB_CLUSTER"
kubectl apply -f "$here/deployment-vote.yaml" >/dev/null
wait_for 60 "the new pod to start" bash -c "[[ -n \"\$(kubectl get pods -n instavote -l app.kubernetes.io/name=vote -o jsonpath='{range .items[*]}{.spec.containers[0].image}{\"\\n\"}{end}' | grep v-bad)\" ]]"
echo "fault applied"
