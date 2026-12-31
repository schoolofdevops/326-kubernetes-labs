#!/usr/bin/env bash
# Applies the ConfigMap banner and the Deployment vote-banner from labs/m23/broken/, which mounts the ConfigMap over the folder of the
# program, and waits until the program in the new pod has failed to start. Nothing in the output names the fault.
# Usage: break.sh
# Exit codes: 0 applied and the program has failed to start, 1 it did not fail within the time, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl
require_context "$LAB_CLUSTER"
kubectl apply -f "$here/configmap-banner.yaml" -f "$here/deployment-vote-banner.yaml" >/dev/null
failed() { kubectl logs -n instavote -l app.kubernetes.io/name=vote-banner --tail=30 2>/dev/null | grep -q 'failed to boot'; }
wait_for 120 "the program in the vote-banner pod to fail" failed
echo "fault applied"
