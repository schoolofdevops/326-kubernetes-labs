#!/usr/bin/env bash
# Writes labs/m13/work-pod-wrong-command.yaml (a web front end Pod whose start command names a file that does not exist) and applies it.
# Usage: break.sh
# Exit codes: 0 applied, 1 could not apply, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl
require_context "$LAB_CLUSTER"
cp "$here/../optional/pod-wrong-command.yaml" "$here/../work-pod-wrong-command.yaml"
kubectl delete pod debug-command -n instavote --ignore-not-found --wait=true >/dev/null
kubectl apply -f "$here/../work-pod-wrong-command.yaml" >/dev/null
kubectl wait --for=jsonpath='{.status.containerStatuses[0].restartCount}'=1 pod/debug-command -n instavote --timeout=2m >/dev/null
