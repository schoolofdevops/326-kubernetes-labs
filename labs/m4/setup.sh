#!/usr/bin/env bash
# Module 4 starting state: the lab cluster k8s-lab runs (four nodes, a registry its nodes can pull from), the web front
# end images localhost:5001/instavote/vote:v1 and :v2 are in the registry, and the default namespace is empty of
# the course's own objects. Safe to run twice. Usage: setup.sh [--help]
# Exit codes: 0 ready, 1 ran correctly but the state is not as expected, 2 wrong call or the machine cannot run it.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../tools/lib.sh"

case "${1:-}" in
  "") ;;
  --help|-h) echo "Usage: setup.sh"; echo "Makes sure the lab cluster and the web front end images v1 and v2 exist. Safe to run twice."; exit 0 ;;
  *) die 2 "unknown argument: $1 (try --help)" ;;
esac

need_docker; need_tool curl; need_tool jq "needed to read the registry's tag list"; need_kind; need_kubectl
"$here/../tools/cluster.sh" create >&2
require_context "$LAB_CLUSTER"
"$here/../tools/images.sh" build vote v1 >&2
"$here/../tools/images.sh" build vote v2 >&2
echo "module 4 is ready: cluster ${LAB_CLUSTER} with $(kubectl get nodes --no-headers | wc -l | tr -d ' ') nodes, images vote:v1 and vote:v2 in localhost:${REGISTRY_PORT}"
echo "current context: $(kubectl config current-context)"
