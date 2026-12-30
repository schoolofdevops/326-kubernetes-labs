#!/usr/bin/env bash
# Writes labs/m12/work-pod-shell-start.yaml (a Pod whose start command is a shell that runs the program as a child) and applies it.
# Usage: break.sh
# Exit codes: 0 applied, 1 could not apply, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl
require_context "$LAB_CLUSTER"
cp "$here/../optional/pod-shell-start.yaml" "$here/../work-pod-shell-start.yaml"
kubectl delete pod shell-start -n instavote --ignore-not-found --wait=true >/dev/null
kubectl apply -f "$here/../work-pod-shell-start.yaml" >/dev/null
kubectl wait --for=condition=Ready pod/shell-start -n instavote --timeout=2m >/dev/null
