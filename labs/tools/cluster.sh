#!/usr/bin/env bash
# Create, reset or delete the lab cluster. The local registry (container kind-registry) is started first and wired
# to the cluster the way the kind documentation describes (https://kind.sigs.k8s.io/docs/user/local-registry/).
# Usage: cluster.sh create [single|multi|ha|nocni] | reset [single|multi|ha|nocni] | delete  [--cluster <name>] [--timeout <seconds>]
# Exit codes: 0 ready, 1 ran correctly but the cluster is not ready in time, 2 wrong call or the machine cannot run it.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/lib.sh"

usage() {
  cat <<USAGE
Usage: cluster.sh create [single|multi|ha|nocni] [--cluster <name>] [--timeout <seconds>]
       cluster.sh reset  [single|multi|ha|nocni] [--cluster <name>] [--timeout <seconds>]
       cluster.sh delete [--cluster <name>]
  create   start the registry, create the cluster from labs/clusters/kind-<topology>.yaml, wait until its nodes are
           Ready, connect the registry to it, and print the current kubectl context. Default topology: multi.
           Safe to run twice: an existing cluster is left as it is.
  reset    delete the cluster and create it again
  delete   remove the cluster; the registry and the images in it stay
Topologies: single (1 control plane), multi (1 control plane, 3 workers), ha (3 control planes, 3 workers),
            nocni (multi without a pod network and kube-proxy; nodes stay NotReady until you install a network plugin).
Options:
  --cluster <name>   cluster name (default: ${LAB_CLUSTER}); kubectl context is kind-<name>
  --timeout <sec>    how long to wait for the nodes (default: 180)
Environment:
  LAB_HTTP_PORT, LAB_HTTPS_PORT   host ports for node ports 30080 and 30443 (defaults 8080 and 8443). They apply to the
                                  cluster named ${LAB_CLUSTER}; any other cluster gets random free host ports.
  LAB_ETCD_DIR                    keep etcd on this host directory (memory-backed or fast disk), one subdirectory per control-plane
                                  node; for a build host with a slow disk; not needed on a learner machine.
Exit codes: 0 ready, 1 not ready in time, 2 wrong call or this machine cannot run it.
USAGE
}

cmd="${1:-}"; [[ $# -gt 0 ]] && shift
topology=multi; cluster="$LAB_CLUSTER"; timeout=180
while [[ $# -gt 0 ]]; do
  case "$1" in
    single|multi|ha|nocni) topology="$1"; shift ;;
    --cluster) cluster="${2:?--cluster needs a name}"; shift 2 ;;
    --timeout) timeout="${2:?--timeout needs a number}"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) usage >&2; die 2 "unknown argument: $1" ;;
  esac
done
[[ "$timeout" =~ ^[0-9]+$ ]] || die 2 "--timeout needs a whole number of seconds"
ctx="kind-$cluster"

http_port="${LAB_HTTP_PORT:-8080}"; https_port="${LAB_HTTPS_PORT:-8443}"
# Another cluster than the default one gets random free host ports (hostPort 0), so two clusters never fight over 8080.
[[ "$cluster" == "$LAB_CLUSTER" ]] || { http_port=0; https_port=0; }

# Optional: LAB_ETCD_DIR puts /var/lib/etcd of every control-plane node on a host directory (for a slow-disk build host).
etcd_dir="${LAB_ETCD_DIR:-}"
if [[ -n "$etcd_dir" ]]; then
  [[ -d "$etcd_dir" ]] || die 2 "LAB_ETCD_DIR is set to '${etcd_dir}', which is not a directory; create it first or unset the variable"
  [[ "$etcd_dir" == /* && "$etcd_dir" != / ]] || die 2 "LAB_ETCD_DIR must be an absolute path other than /"
  etcd_dir="${etcd_dir%/}"
fi
etcd_marker=.made-by-cluster.sh

# etcd_node_dirs <cluster file>: the host directory for each control-plane node in the file, one per line.
etcd_node_dirs() {
  local n=0 line
  while IFS= read -r line; do
    [[ "$line" =~ ^[[:space:]]*-[[:space:]]+role:[[:space:]]+control-plane[[:space:]]*$ ]] || continue
    n=$((n + 1)); printf '%s/%s-cp%s\n' "$etcd_dir" "$cluster" "$n"
  done <"$1"
}

# The cluster file with the host ports filled in. The files keep 8080 and 8443 so that they read as plain kind configs.
# With LAB_ETCD_DIR set, every control-plane node also gets an extraMounts entry for /var/lib/etcd.
render_config() {
  local cfg; cfg="$(<"$1")"
  cfg="${cfg//hostPort: 8080/hostPort: $http_port}"
  cfg="${cfg//hostPort: 8443/hostPort: $https_port}"
  if [[ -n "$etcd_dir" ]]; then
    local out="" line n=0 ind
    while IFS= read -r line; do
      out+="$line"$'\n'
      if [[ "$line" =~ ^([[:space:]]*)-[[:space:]]+role:[[:space:]]+control-plane[[:space:]]*$ ]]; then
        n=$((n + 1)); ind="${BASH_REMATCH[1]}  "
        out+="${ind}extraMounts:"$'\n'"${ind}  - hostPath: ${etcd_dir}/${cluster}-cp${n}"$'\n'"${ind}    containerPath: /var/lib/etcd"$'\n'
      fi
    done <<<"$cfg"
    cfg="${out%$'\n'}"
  fi
  printf '%s\n' "$cfg"
}

# Create the per-node directories (new or empty only) and mark them as made by this script.
prepare_etcd_dirs() {
  local d
  while IFS= read -r d; do
    if [[ -e "$d" ]]; then
      [[ -d "$d" && -f "$d/$etcd_marker" && "$(ls -A "$d")" == "$etcd_marker" ]] \
        || die 2 "${d} exists and is not an empty directory made by this script; remove it or choose another LAB_ETCD_DIR"
    else
      mkdir "$d"; : >"$d/$etcd_marker"
    fi
  done < <(etcd_node_dirs "$1")
}

# Remove the per-node directories this script made for this cluster. Only paths directly under LAB_ETCD_DIR that carry
# the marker are touched. The etcd files belong to root, so they are emptied from inside the node while it still exists.
cleanup_etcd_dirs() {
  [[ -n "$etcd_dir" ]] || return 0
  local d node
  for d in "$etcd_dir/${cluster}"-cp[0-9]*; do
    [[ -d "$d" && -f "$d/$etcd_marker" ]] || continue
    case "$d" in "$etcd_dir"/?*) ;; *) continue ;; esac
    node="${d##*/}"; node="${node%-cp*}-control-plane"
    [[ "${d##*-cp}" == 1 ]] || node="${node}${d##*-cp}"
    docker exec "$node" sh -c 'find /var/lib/etcd -mindepth 1 -delete' >/dev/null 2>&1 || true
    rm -rf -- "${d:?}" 2>/dev/null || log "could not remove ${d}; remove it by hand before the next create"
  done
}

port_taken() { (exec 3<>"/dev/tcp/127.0.0.1/$1") 2>/dev/null; }

# Connect the registry to the cluster network and tell every node's containerd to reach localhost:5001 through it.
wire_registry() {
  local node dir="/etc/containerd/certs.d/localhost:${REGISTRY_PORT}"
  if [[ "$(docker inspect -f '{{json .NetworkSettings.Networks.kind}}' "$REGISTRY_NAME")" == null ]]; then
    log "connecting ${REGISTRY_NAME} to the kind network"
    docker network connect kind "$REGISTRY_NAME"
  fi
  for node in $(kind get nodes --name "$cluster"); do
    docker exec "$node" mkdir -p "$dir"
    printf '[host."http://%s:5000"]\n' "$REGISTRY_NAME" | docker exec -i "$node" cp /dev/stdin "$dir/hosts.toml"
  done
  # A convention from the Kubernetes enhancement 1755: tools can find the local registry from this ConfigMap.
  kubectl --context "$ctx" apply -f - >/dev/null <<YAML
apiVersion: v1
kind: ConfigMap
metadata:
  name: local-registry-hosting
  namespace: kube-public
data:
  localRegistryHosting.v1: |
    host: "localhost:${REGISTRY_PORT}"
    help: "https://kind.sigs.k8s.io/docs/user/local-registry/"
YAML
}

do_delete() {
  if ! kind_cluster_exists "$cluster"; then log "cluster ${cluster} does not exist; nothing to delete"; return 0; fi
  log "deleting cluster ${cluster}"
  cleanup_etcd_dirs
  # On some hosts the first delete answers "did not receive an exit event"; a second try a few seconds later works.
  local try
  for try in 1 2 3 4 5; do
    if kind delete cluster --name "$cluster" >/dev/null 2>&1; then return 0; fi
    log "delete did not finish (attempt ${try} of 5); waiting 10 seconds and trying again"
    sleep 10
  done
  die 1 "kind could not delete cluster ${cluster}"
}

do_create() {
  local file="$here/../clusters/kind-${topology}.yaml"
  [[ -f "$file" ]] || die 2 "no cluster file for topology '${topology}' (expected ${file#"$here"/../})"
  if kind_cluster_exists "$cluster"; then
    log "cluster ${cluster} already exists; leaving it as it is"
  else
    if [[ "$cluster" == "$LAB_CLUSTER" ]]; then
      for p in "$http_port" "$https_port"; do
        ! port_taken "$p" || die 2 "host port ${p} is already in use; free it, or choose other ports, for example: LAB_HTTP_PORT=18080 LAB_HTTPS_PORT=18443 $0 create ${topology}"
      done
    fi
    log "creating cluster ${cluster} (${topology}) from ${KIND_NODE_IMAGE%%@*}; this takes one to a few minutes"
    # Without a pod network the control plane never turns Ready, so the nocni cluster is not waited for.
    local out wait_flag=(--wait "${timeout}s")
    [[ "$topology" != nocni ]] || wait_flag=()
    [[ -z "$etcd_dir" ]] || prepare_etcd_dirs "$file"
    out="$(render_config "$file" | kind create cluster --name "$cluster" --image "$KIND_NODE_IMAGE" --config - ${wait_flag[@]+"${wait_flag[@]}"} 2>&1)" \
      || { printf '%s\n' "$out" >&2; die 1 "kind could not create cluster ${cluster}"; }
  fi
  wire_registry
  if [[ "$topology" != nocni ]]; then
    log "waiting for every node to be Ready"
    kubectl --context "$ctx" wait --for=condition=Ready nodes --all --timeout "${timeout}s" >/dev/null \
      || die 1 "the nodes of ${cluster} were not all Ready after ${timeout}s"
  fi
  echo "cluster ${cluster} is ready ($(kubectl --context "$ctx" get nodes --no-headers | wc -l | tr -d ' ') nodes)"
  echo "current context: $(kubectl config current-context)"
}

case "$cmd" in
  --help|-h) usage ;;
  create) need_docker; need_kind; need_kubectl; "$here/registry.sh" start >&2; do_create ;;
  reset)  need_docker; need_kind; need_kubectl; "$here/registry.sh" start >&2; do_delete; do_create ;;
  delete) need_docker; need_kind; do_delete; echo "current context: $(kubectl config current-context 2>/dev/null || echo none)" ;;
  *) usage >&2; die 2 "unknown or missing command: ${cmd:-<none>}" ;;
esac
