#!/usr/bin/env bash
# Writes the working manifest labs/m11/work-deployment-vote.yaml (the finished Deployment without its startup probe and with a
# strict liveness probe: every 2 seconds, one failure restarts the container) and applies it.
# Usage: break.sh
# Exit codes: 0 applied, 1 could not apply, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl
require_context "$LAB_CLUSTER"
awk '/startupProbe:/{skip=1; next} /readinessProbe:/{skip=0} !skip' "$here/../solution/deployment-vote.yaml" \
  | sed 's/periodSeconds: 5$/periodSeconds: 2/; s/failureThreshold: 3$/failureThreshold: 1/' > "$here/../work-deployment-vote.yaml"
kubectl apply -f "$here/../work-deployment-vote.yaml" >/dev/null
