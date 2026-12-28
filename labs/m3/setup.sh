#!/usr/bin/env bash
# Module 3 starting state: Docker, kind and kubectl are usable, the local registry runs on localhost:5001, and the
# web front end image localhost:5001/instavote/vote:v1 exists locally and in the registry (built here if module 2 did not).
# There is no lab cluster yet: you create it in Part A. Safe to run twice. Usage: setup.sh [--help]
# Exit codes: 0 ready, 1 ran correctly but the state is not as expected, 2 wrong call or the machine cannot run it.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../tools/lib.sh"

case "${1:-}" in
  "") ;;
  --help|-h) echo "Usage: setup.sh"; echo "Checks the tools, starts the local registry and makes sure the web front end image exists. Safe to run twice."; exit 0 ;;
  *) die 2 "unknown argument: $1 (try --help)" ;;
esac

need_docker; need_tool curl; need_kind; need_kubectl
log "Docker engine $(docker version --format '{{.Server.Version}}'), $(kind version | cut -d' ' -f1-2), kubectl $(kubectl version --client | sed -n 's/^Client Version: //p')"
"$here/../tools/registry.sh" start >&2

image="localhost:${REGISTRY_PORT}/instavote/vote:v1"
if docker image inspect "$image" >/dev/null 2>&1; then
  log "image ${image} is already built"
else
  log "building ${image} from labs/app/src/vote (about a minute the first time)"
  docker build -q -t "$image" "$here/../app/src/vote" >/dev/null
fi
if curl -fs "http://127.0.0.1:${REGISTRY_PORT}/v2/instavote/vote/tags/list" 2>/dev/null | grep -q '"v1"'; then
  log "tag v1 is already in the registry"
else
  log "pushing ${image} to the registry"
  docker push -q "$image" >/dev/null
fi

if kind_cluster_exists "$LAB_CLUSTER"; then
  echo "note: a cluster named ${LAB_CLUSTER} already exists. Part A creates it, so remove it first: kind delete cluster --name ${LAB_CLUSTER}"
fi
echo "module 3 is ready: ${image} is built and in the registry on localhost:${REGISTRY_PORT}"
