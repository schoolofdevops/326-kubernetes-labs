#!/usr/bin/env bash
# Writes the working manifest labs/m9/work-service-vote.yaml (a copy of the finished Service with one label edited, the way a
# review slip would leave it) and applies it to the namespace instavote.
# Usage: break.sh
# Exit codes: 0 applied, 1 could not apply, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl
require_context "$LAB_CLUSTER"
sed '/^spec:/,$ s/app.kubernetes.io\/name: vote$/app.kubernetes.io\/name: vote-web/' "$here/../solution/service-vote.yaml" > "$here/../work-service-vote.yaml"
kubectl apply -f "$here/../work-service-vote.yaml" >/dev/null
