#!/usr/bin/env bash
# Build the application images from labs/app/src/ and push them to the local registry as
# localhost:5001/instavote/<service>:<version>. An image the registry already holds is skipped.
# Usage: images.sh build <service> <version> | build all | list
# Exit codes: 0 every requested image is in the registry, 1 a build or a push failed, 2 wrong call or the machine cannot run it.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/lib.sh"

usage() {
  cat <<USAGE
Usage: images.sh build <service> <version> [--force]
       images.sh build all [--force]
       images.sh list
  build   build from labs/app/src/<service> and push to localhost:${REGISTRY_PORT}/instavote/<service>:<version>
          services and versions: vote v1 v2 v3 v-bad | worker v1 | result v1
          An image that the registry already holds is skipped (--force builds it again). Safe to run twice.
  list    print the tags the registry holds for each service
Needs the local registry (labs/tools/registry.sh start) and plain "docker build"; buildx is not required.
Exit codes: 0 as requested, 1 a build or push failed, 2 wrong call or this machine cannot run it.
USAGE
}

# service:version pairs that "build all" makes. v-bad is the same code as v1 with FAIL_READY=true.
ALL=(vote:v1 vote:v2 vote:v3 vote:v-bad worker:v1 result:v1)

in_registry() { curl -fs --max-time 5 "http://127.0.0.1:${REGISTRY_PORT}/v2/instavote/$1/tags/list" 2>/dev/null | jq -e --arg v "$2" '.tags // [] | index($v)' >/dev/null 2>&1; }

build_one() {
  local svc="$1" ver="$2" ref args=()
  case "$svc:$ver" in
    vote:v1|vote:v2|vote:v3) args=(--build-arg "APP_VERSION=$ver") ;;
    vote:v-bad) args=(--build-arg "APP_VERSION=v1" --build-arg "FAIL_READY=true") ;;
    worker:v1|result:v1) args=(--build-arg "APP_VERSION=$ver") ;;
    *) die 2 "there is no image ${svc}:${ver} (services and versions: vote v1 v2 v3 v-bad, worker v1, result v1)" ;;
  esac
  ref="localhost:${REGISTRY_PORT}/instavote/${svc}:${ver}"
  if [[ "$force" == 0 ]] && in_registry "$svc" "$ver"; then log "${ref} is already in the registry"; return 0; fi
  log "building ${ref}"
  docker build -q "${args[@]}" -t "$ref" "$here/../app/src/${svc}" >/dev/null || die 1 "docker build failed for ${ref}"
  log "pushing ${ref}"
  docker push -q "$ref" >/dev/null || die 1 "docker push failed for ${ref}"
}

cmd="${1:-}"; [[ $# -gt 0 ]] && shift
force=0; rest=()
for a in "$@"; do
  case "$a" in
    --force) force=1 ;;
    --help|-h) usage; exit 0 ;;
    *) rest+=("$a") ;;
  esac
done
[[ "$cmd" != "--help" && "$cmd" != "-h" ]] || { usage; exit 0; }

case "$cmd" in
  build)
    need_docker; need_tool curl; need_tool jq "needed to read the registry's tag list"
    "$here/registry.sh" start >&2
    if [[ "${rest[0]:-}" == all && ${#rest[@]} -eq 1 ]]; then
      for p in "${ALL[@]}"; do build_one "${p%%:*}" "${p##*:}"; done
    elif [[ ${#rest[@]} -eq 2 ]]; then
      build_one "${rest[0]}" "${rest[1]}"
    else
      usage >&2; die 2 "build needs a service and a version, or the word all"
    fi
    echo "images ready in localhost:${REGISTRY_PORT}/instavote"
    ;;
  list)
    need_tool curl; need_tool jq "needed to read the registry's tag list"
    for s in vote worker result; do
      printf '%s: ' "$s"; curl -fs --max-time 5 "http://127.0.0.1:${REGISTRY_PORT}/v2/instavote/${s}/tags/list" | jq -r '(.tags // []) | sort | join(" ")' || echo "(none)"
    done
    ;;
  *) usage >&2; die 2 "unknown or missing command: ${cmd:-<none>}" ;;
esac
