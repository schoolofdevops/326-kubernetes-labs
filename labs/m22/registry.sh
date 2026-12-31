#!/usr/bin/env bash
# The private registry of module 22: a second registry container (m22-registry) beside kind-registry, with basic authentication.
# It is reached as localhost:5002 from the host and from the nodes of the lab cluster. kind-registry is not touched.
# The login is a published lab placeholder (labs/versions.env). The password file and the Docker login this script makes are written
# to labs/m22/.work/, which .gitignore keeps out of Git; nothing here prints the password file or the login.
# Usage: registry.sh start | push <name:tag> | status | stop
# Exit codes: 0 as expected, 1 not running / did not become ready, 2 wrong call or the machine cannot run it.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../tools/lib.sh"

work="$here/.work"
name="$M22_REGISTRY_NAME"
host="localhost:${M22_REGISTRY_PORT}"

usage() {
  cat <<USAGE
Usage: registry.sh start | push <name:tag> | status | stop
  start          start the container ${name} (registry with basic authentication) on 127.0.0.1:${M22_REGISTRY_PORT}, connect it to the kind
                 network and tell every node of the lab cluster to reach ${host} through it
  push <image>   copy localhost:${REGISTRY_PORT}/instavote/<image> (for example vote:v3) to the private registry, logged in
  status         print "running" and exit 0, or "not running" and exit 1
  stop           remove the container, the node settings and the files under labs/m22/.work
The login is the lab placeholder ${M22_REGISTRY_USER} / ${M22_REGISTRY_PASSWORD}.
USAGE
}

state() { docker inspect -f '{{.State.Status}}' "$name" 2>/dev/null || true; }
port_taken() { (exec 3<>"/dev/tcp/127.0.0.1/${M22_REGISTRY_PORT}") 2>/dev/null; }
refuses_anonymous() { [[ "$(curl -s -o /dev/null -w '%{http_code}' --max-time 2 "http://127.0.0.1:${M22_REGISTRY_PORT}/v2/" || true)" == 401 ]]; }

wire_nodes() {
  local node dir="/etc/containerd/certs.d/${host}"
  if [[ "$(docker inspect -f '{{json .NetworkSettings.Networks.kind}}' "$name")" == null ]]; then
    log "connecting ${name} to the kind network"
    docker network connect kind "$name"
  fi
  for node in $(kind get nodes --name "$LAB_CLUSTER" 2>/dev/null); do
    docker exec "$node" mkdir -p "$dir"
    printf '[host."http://%s:5000"]\n' "$name" | docker exec -i "$node" cp /dev/stdin "$dir/hosts.toml"
  done
}

cmd="${1:-}"; shift || true
case "$cmd" in
  --help|-h) usage ;;
  start)
    need_docker; need_tool curl; need_kind
    kind_cluster_exists "$LAB_CLUSTER" || die 2 "the lab cluster ${LAB_CLUSTER} does not exist; run labs/m22/setup.sh first"
    case "$(state)" in
      running) log "${name} is already running" ;;
      "")
        port_taken && die 2 "port ${M22_REGISTRY_PORT} is already in use by something that is not the container ${name}; free it and run this again"
        mkdir -p "$work"
        if [[ ! -s "$work/htpasswd" ]]; then
          log "making the password file for the registry login"
          docker run --rm --entrypoint htpasswd "$HTPASSWD_IMAGE" -Bbn "$M22_REGISTRY_USER" "$M22_REGISTRY_PASSWORD" > "$work/htpasswd" \
            || die 2 "could not make the password file with ${HTPASSWD_IMAGE}"
        fi
        log "creating the registry container ${name} on 127.0.0.1:${M22_REGISTRY_PORT}"
        docker run -d --name "$name" -p "127.0.0.1:${M22_REGISTRY_PORT}:5000" -v "$work/htpasswd:/auth/htpasswd:ro" \
          -e REGISTRY_AUTH=htpasswd -e REGISTRY_AUTH_HTPASSWD_REALM=m22 -e REGISTRY_AUTH_HTPASSWD_PATH=/auth/htpasswd \
          "$REGISTRY_IMAGE" >/dev/null ;;
      *) die 2 "container ${name} is in state '$(state)'; run labs/m22/registry.sh stop and start again" ;;
    esac
    wire_nodes
    log "waiting for the registry to answer and to ask for a login"
    wait_for 60 "the registry on 127.0.0.1:${M22_REGISTRY_PORT} to refuse an anonymous request" refuses_anonymous
    echo "private registry ready at ${host} (login required, user ${M22_REGISTRY_USER})"
    ;;
  push)
    img="${1:?push needs an image such as vote:v3}"
    need_docker
    [[ "$(state)" == running ]] || die 1 "the registry ${name} is not running; run labs/m22/registry.sh start"
    src="localhost:${REGISTRY_PORT}/instavote/${img}"; dst="${host}/instavote/${img}"
    docker image inspect "$src" >/dev/null 2>&1 || die 1 "the image ${src} is not on this machine; run labs/m22/setup.sh"
    mkdir -p "$work/docker"
    printf '%s' "$M22_REGISTRY_PASSWORD" | DOCKER_CONFIG="$work/docker" docker login "$host" -u "$M22_REGISTRY_USER" --password-stdin >/dev/null 2>&1 \
      || die 1 "docker login to ${host} failed"
    docker tag "$src" "$dst"
    DOCKER_CONFIG="$work/docker" docker push -q "$dst" >/dev/null || die 1 "docker push of ${dst} failed"
    echo "pushed ${dst}"
    ;;
  status)
    need_docker
    if [[ "$(state)" == running ]] && refuses_anonymous; then echo running; else echo "not running"; exit 1; fi
    ;;
  stop)
    need_docker
    if [[ -n "$(state)" ]]; then log "removing ${name}"; docker rm -f "$name" >/dev/null; else log "${name} does not exist"; fi
    for node in $(kind get nodes --name "$LAB_CLUSTER" 2>/dev/null || true); do
      docker exec "$node" rm -rf "/etc/containerd/certs.d/${host}" >/dev/null 2>&1 || true
    done
    rm -rf "$work"
    ;;
  *) usage >&2; die 2 "unknown or missing command: ${cmd:-<none>}" ;;
esac
