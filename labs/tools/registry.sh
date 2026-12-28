#!/usr/bin/env bash
# The local image registry: a container named kind-registry, reached as localhost:5001.
# Usage: registry.sh start|status|stop [--timeout <seconds>]
# Exit codes: 0 as expected, 1 not running / did not become ready, 2 wrong call or the machine cannot start it.
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

usage() {
  cat <<USAGE
Usage: registry.sh start|status|stop [--timeout <seconds>]
  start    create the registry container if it is missing, start it if it is stopped, wait until it answers
  status   print "running" and exit 0, or "not running" and exit 1
  stop     stop the container; the images pushed to it stay inside it
The registry is the container ${REGISTRY_NAME}, published on 127.0.0.1:${REGISTRY_PORT}.
USAGE
}

cmd="${1:-}"; shift || true
timeout=60
while [[ $# -gt 0 ]]; do
  case "$1" in
    --timeout) timeout="${2:?--timeout needs a number}"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) usage >&2; die 2 "unknown argument: $1" ;;
  esac
done

state() { docker inspect -f '{{.State.Status}}' "$REGISTRY_NAME" 2>/dev/null || true; }
answers() { curl -fs --max-time 2 "http://127.0.0.1:${REGISTRY_PORT}/v2/" >/dev/null; }
port_taken() { (exec 3<>"/dev/tcp/127.0.0.1/${REGISTRY_PORT}") 2>/dev/null; }

case "$cmd" in
  --help|-h) usage ;;
  start)
    need_docker; need_tool curl
    case "$(state)" in
      running) log "registry container ${REGISTRY_NAME} is already running" ;;
      exited|created)
        log "starting the stopped container ${REGISTRY_NAME}"
        docker start "$REGISTRY_NAME" >/dev/null ;;
      "")
        if port_taken; then
          die 2 "port ${REGISTRY_PORT} is already in use by something that is not the container ${REGISTRY_NAME}; free it and run this again"
        fi
        log "creating the registry container ${REGISTRY_NAME} on 127.0.0.1:${REGISTRY_PORT}"
        docker run -d --restart=always --name "$REGISTRY_NAME" \
          -p "127.0.0.1:${REGISTRY_PORT}:5000" "$REGISTRY_IMAGE" >/dev/null ;;
      *) die 2 "container ${REGISTRY_NAME} is in state '$(state)'; remove it by hand and run this again" ;;
    esac
    log "waiting for the registry to answer"
    wait_for "$timeout" "the registry on 127.0.0.1:${REGISTRY_PORT}" answers
    echo "registry ready at localhost:${REGISTRY_PORT}"
    ;;
  status)
    need_docker
    if [[ "$(state)" == running ]] && answers; then echo running; else echo "not running"; exit 1; fi
    ;;
  stop)
    need_docker
    if [[ "$(state)" == running ]]; then log "stopping ${REGISTRY_NAME}"; docker stop "$REGISTRY_NAME" >/dev/null; else log "${REGISTRY_NAME} is not running"; fi
    ;;
  *) usage >&2; die 2 "unknown or missing command: ${cmd:-<none>}" ;;
esac
