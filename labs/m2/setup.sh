#!/usr/bin/env bash
# Module 2 starting state: Docker answers, buildx is present, and the local registry runs on localhost:5001.
# Safe to run twice. Usage: setup.sh [--help]
# Exit codes: 0 ready, 1 ran correctly but the state is not as expected, 2 wrong call or the machine cannot run it.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../tools/lib.sh"

case "${1:-}" in
  "") ;;
  --help|-h) echo "Usage: setup.sh"; echo "Checks Docker and starts the local registry. Safe to run twice."; exit 0 ;;
  *) die 2 "unknown argument: $1 (try --help)" ;;
esac

need_docker
need_tool curl
docker buildx version >/dev/null 2>&1 || die 2 "docker buildx is missing; update Docker"
log "Docker engine $(docker version --format '{{.Server.Version}}')"
"$here/../tools/registry.sh" start
echo "module 2 is ready: build with docker, push to localhost:${REGISTRY_PORT}"
