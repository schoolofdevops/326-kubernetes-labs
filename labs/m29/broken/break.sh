#!/usr/bin/env bash
# The fault of Part F: upgrades the release pgdb to an image tag that does not exist (17.99), without --wait (Helm 4 then reports the revision as deployed),
# and waits until the pod is held in Init:ImagePullBackOff or Init:ErrImagePull. Nothing in the output names the fault. Uses --repo, so it needs no repository entry.
# Usage: break.sh
# Exit codes: 0 applied, 1 the pod did not show the symptom in time, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl; need_tool helm
require_context "$LAB_CLUSTER"
helm upgrade "$M29_RELEASE" "$M29_CHART" --repo "$M29_CHART_REPO_URL" --version "$M29_CHART_VERSION" -n instavote \
  -f "$here/../solution/values-db-upgraded.yaml" --set image.tag=17.99 >/dev/null
wait_for 120 "the pod to show a pull error" bash -c 'kubectl get pod pgdb-postgres-0 -n instavote -o jsonpath="{.status.initContainerStatuses[0].state.waiting.reason}" | grep -q Image'
echo "change applied"
