#!/usr/bin/env bash
# Module 5 starting state: the lab cluster k8s-lab runs (four nodes), the web front end image localhost:5001/instavote/vote:v2
# is in the registry, and the Deployment vote (four copies) and the Service vote from module 4 run in the default namespace.
# Safe to run twice. Usage: setup.sh [--help]
# Exit codes: 0 ready, 1 ran correctly but the state is not as expected, 2 wrong call or the machine cannot run it.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../tools/lib.sh"

case "${1:-}" in
  "") ;;
  --help|-h) echo "Usage: setup.sh"; echo "Makes sure the lab cluster, the web front end image v2 and the Deployment and Service vote exist. Safe to run twice."; exit 0 ;;
  *) die 2 "unknown argument: $1 (try --help)" ;;
esac

need_docker; need_tool curl; need_tool jq "needed to read the registry's tag list"; need_kind; need_kubectl
"$here/../tools/cluster.sh" create >&2
require_context "$LAB_CLUSTER"
"$here/../tools/images.sh" build vote v2 >&2
kubectl apply -f "$here/../app/checkpoints/m5/" >&2
kubectl rollout status deployment/vote --timeout=3m >&2 || die 1 "the Deployment vote did not finish rolling out"
echo "module 5 is ready: cluster ${LAB_CLUSTER} with $(kubectl get nodes --no-headers | wc -l | tr -d ' ') nodes, Deployment vote with $(kubectl get deployment vote -o jsonpath='{.status.readyReplicas}') ready copies"
echo "current context: $(kubectl config current-context)"
