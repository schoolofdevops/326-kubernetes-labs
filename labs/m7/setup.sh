#!/usr/bin/env bash
# Module 7 starting state: the lab cluster k8s-lab runs (four nodes), the Deployment vote (four pods, image tag v2) and
# the Service vote run in the default namespace, and the worker image is in the local registry. No worker Pod exists yet.
# A worker Pod from an earlier run is left as it is. Safe to run twice.
# Usage: setup.sh [--help]
# Exit codes: 0 ready, 1 ran correctly but the state is not as expected, 2 wrong call or the machine cannot run it.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../tools/lib.sh"

case "${1:-}" in
  "") ;;
  --help|-h) echo "Usage: setup.sh"; echo "Makes sure the lab cluster, the web front end (Deployment and Service vote) and the worker image exist. Safe to run twice."; exit 0 ;;
  *) die 2 "unknown argument: $1 (try --help)" ;;
esac

need_docker; need_tool curl; need_tool jq "needed to read the registry's tag list"; need_kind; need_kubectl
"$here/../tools/cluster.sh" create >&2
require_context "$LAB_CLUSTER"
"$here/../tools/images.sh" build vote v2 >&2
"$here/../tools/images.sh" build worker v1 >&2
log "applying the web front end (no change when it is already running)"
kubectl apply -f "$here/../app/checkpoints/m7/" >&2
kubectl rollout status deployment/vote --timeout=3m >&2 || die 1 "the Deployment vote did not become ready"
echo "module 7 is ready: cluster ${LAB_CLUSTER} with $(kubectl get nodes --no-headers | wc -l | tr -d ' ') nodes, Deployment vote with $(kubectl get deployment vote -o jsonpath='{.status.readyReplicas}') ready pods, image worker:v1 in the registry"
echo "current context: $(kubectl config current-context)"
