#!/usr/bin/env bash
# Puts the old manifest labs/m8/drift-deployment.yaml in place (three pods) and, as a teammate would, scales the live Deployment to six.
# Usage: break.sh
# Exit codes: 0 applied, 1 could not apply, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl
require_context "$LAB_CLUSTER"
cp "$here/../solution/deployment-vote.yaml" "$here/../drift-deployment.yaml"
kubectl scale deployment vote --replicas=6 >/dev/null
