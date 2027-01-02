#!/usr/bin/env bash
# Functions shared by the setup, verify and tool scripts. Source this file; do not run it.
# Exit codes (contract): 0 state as expected, 1 ran correctly but state is not as expected, 2 wrong call or the machine cannot run it.

LABS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC1091
. "$LABS_DIR/versions.env"

# One line per step, on standard error.
log() { printf '==> %s\n' "$*" >&2; }

# Print a message on standard error and exit with the given code (default 2).
die() {
  local code=2
  if [[ "${1:-}" =~ ^[0-9]+$ ]]; then code="$1"; shift; fi
  printf 'error: %s\n' "$*" >&2
  exit "$code"
}

# need_tool <name> [<hint>]: exit 2 when a tool is missing.
need_tool() {
  command -v "$1" >/dev/null 2>&1 || die 2 "$1 is not installed${2:+ ($2)}"
}

# need_docker: exit 2 unless the Docker engine answers.
need_docker() {
  need_tool docker "install Docker first"
  docker version --format '{{.Server.Version}}' >/dev/null 2>&1 \
    || die 2 "Docker is installed but the engine is not running; start it and run this again"
}

# wait_for <seconds> <description> <command...>: run the command until it succeeds; exit 1 on timeout.
wait_for() {
  local timeout="$1" what="$2"; shift 2
  local end=$((SECONDS + timeout))
  until "$@" >/dev/null 2>&1; do
    if (( SECONDS >= end )); then die 1 "timed out after ${timeout}s waiting for $what"; fi
    sleep 1
  done
}

# need_kind: exit 2 unless kind is installed.
need_kind() {
  need_tool kind "install it from https://kind.sigs.k8s.io/docs/user/quick-start/#installation"
}

# need_kubectl: exit 2 unless kubectl is installed and its minor version is at least KUBECTL_MIN_MINOR.
need_kubectl() {
  need_tool kubectl "install kubectl ${K8S_VERSION}"
  local v minor
  v="$(kubectl version --client 2>/dev/null | sed -n 's/^Client Version: v\{0,1\}//p' | head -1)"
  minor="$(printf '%s' "$v" | cut -d. -f2)"
  [[ "$minor" =~ ^[0-9]+$ ]] || die 2 "cannot read the kubectl version; run: kubectl version --client"
  (( minor >= KUBECTL_MIN_MINOR )) \
    || die 2 "kubectl v${v} is older than 1.${KUBECTL_MIN_MINOR}; install kubectl ${K8S_VERSION} (the first kubectl on your PATH is $(command -v kubectl))"
}

# kind_cluster_exists <name>: succeeds when kind knows a cluster with that name.
kind_cluster_exists() { kind get clusters 2>/dev/null | grep -qx "$1"; }

# require_context <cluster>: exit 2 unless the current kubectl context is kind-<cluster>. Never switches it.
require_context() {
  local now; now="$(kubectl config current-context 2>/dev/null || true)"
  [[ "$now" == "kind-$1" ]] || die 2 "the current kubectl context is '${now:-none}', not 'kind-$1'; switch with: kubectl config use-context kind-$1"
}

# cast_and_count <vote-url> <result-url> [<timeout-seconds>]: the proof that the application works end to end.
# Submits ONE vote with a fresh voter id (header X-Voter-ID; POST <vote-url>/vote with the JSON body {"choice":"cats"}),
# then reads GET <result-url>/votes/<voter id> until the count is 1 or the timeout (default 30) passes.
# Prints the voter id and the count. Returns 0 only when the count is exactly 1; 1 otherwise (including a count above 1).
cast_and_count() {
  local vote_url="${1:?cast_and_count needs the vote URL}" result_url="${2:?cast_and_count needs the result URL}" timeout="${3:-30}"
  local voter code end count body
  need_tool curl; need_tool jq "needed to read the count"
  voter="lab-$(date +%s)-$RANDOM$RANDOM"
  code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 -X POST "${vote_url%/}/vote" \
    -H 'Content-Type: application/json' -H "X-Voter-ID: ${voter}" -d '{"choice":"cats"}' || true)"
  if [[ "$code" != 200 ]]; then echo "voter=${voter} vote-status=${code:-none} count=0"; return 1; fi
  end=$((SECONDS + timeout)); count=0
  while :; do
    body="$(curl -s --max-time 5 "${result_url%/}/votes/${voter}" || true)"
    count="$(printf '%s' "$body" | jq -r '.votes // 0' 2>/dev/null || echo 0)"
    [[ "$count" =~ ^[0-9]+$ ]] || count=0
    (( count >= 1 )) && break
    (( SECONDS >= end )) && break
    sleep 1
  done
  echo "voter=${voter} count=${count}"
  (( count == 1 ))
}

# apply_checkpoint <dir>: apply the manifests of an application checkpoint (labs/app/checkpoints/mN or labs/app/base).
# From module 9 a checkpoint holds namespace-*.yaml files and manifests that name that namespace. kubectl applies the
# files of a folder in name order, so the namespace files go first; the rest of the folder follows. Added by m9 (S41).
apply_checkpoint() {
  local dir="${1:?apply_checkpoint needs a folder}" f
  for f in "$dir"/namespace-*.yaml; do
    [[ -e "$f" ]] && kubectl apply -f "$f" >&2
  done
  kubectl apply -f "$dir" >&2
}

# prepull_images <image>...: pull the given images into every worker node of the lab cluster with crictl, one node and one
# image at a time, so that a lab does not wait on a download (or load the node's disk) while a Pod starts. A failed pull
# is reported and ignored: the kubelet pulls the image later. Added by m10 (S46).
prepull_images() {
  local node img
  for node in $(kind get nodes --name "${LAB_CLUSTER}" 2>/dev/null | grep -v control-plane); do
    for img in "$@"; do
      docker exec "$node" crictl pull "$img" >/dev/null 2>&1 || log "could not pull ${img} into ${node}; the kubelet will pull it later"
    done
  done
}

# build_vote_release <version>...: build the web front end image under an extra release tag (v4, v5, ...) with plain docker build
# and push it to the local registry. images.sh knows only v1, v2, v3 and v-bad; a lab that needs more releases of the same
# program calls this. The program is the one in labs/app/src/vote; only the version it reports differs. A tag the registry
# already holds is skipped. Added by m16 (S79).
build_vote_release() {
  local ver ref
  for ver in "$@"; do
    ref="localhost:${REGISTRY_PORT}/instavote/vote:${ver}"
    if curl -fs --max-time 5 "http://127.0.0.1:${REGISTRY_PORT}/v2/instavote/vote/tags/list" 2>/dev/null | jq -e --arg v "$ver" '.tags // [] | index($v)' >/dev/null 2>&1; then
      log "${ref} is already in the registry"; continue
    fi
    log "building ${ref}"
    docker build -q --build-arg "APP_VERSION=${ver}" -t "$ref" "$LABS_DIR/app/src/vote" >/dev/null || die 1 "docker build failed for ${ref}"
    docker push -q "$ref" >/dev/null || die 1 "docker push failed for ${ref}"
  done
}

# apply_checkpoint_secrets_first <dir>: like apply_checkpoint, but the Secret manifests of the folder (secret-*.yaml) are applied
# right after the namespace and before everything else, so that no Pod starts before the Secret it reads exists (a Pod that
# starts first waits in CreateContainerConfigError until the kubelet retries). Use it for the checkpoints of module 23 onwards.
# The Secret manifests of the course hold published lab placeholders only. Added by m22 (S114).
apply_checkpoint_secrets_first() {
  local dir="${1:?apply_checkpoint_secrets_first needs a folder}" f
  for f in "$dir"/namespace-*.yaml; do
    [[ -e "$f" ]] && kubectl apply -f "$f" >&2
  done
  for f in "$dir"/secret-*.yaml; do
    [[ -e "$f" ]] && kubectl apply -f "$f" >&2
  done
  kubectl apply -f "$dir" >&2
}

# remove_cnpg_operator: removes everything the CloudNativePG operator of module 30 leaves on the cluster, in the order that cannot hang:
# the Helm release (when helm and the release exist), the webhook configurations (so that no request waits for a webhook that is gone),
# the cluster roles and bindings, the custom resource definitions (which deletes every custom resource of those types, and through their
# owner references the pods, volume claims, Services and Secrets of each database cluster) and the namespace of the operator. The chart marks its
# definitions with helm.sh/resource-policy: keep, so helm uninstall alone leaves them. Safe to run when nothing is installed. Added by m30 (S173).
remove_cnpg_operator() {
  local ns="${M30_NAMESPACE}" rel="${M30_RELEASE}" crd end
  if command -v helm >/dev/null 2>&1 && helm status "$rel" -n "$ns" >/dev/null 2>&1; then
    helm uninstall "$rel" -n "$ns" --wait --timeout 3m >&2 || true
  fi
  kubectl delete mutatingwebhookconfiguration cnpg-mutating-webhook-configuration --ignore-not-found >&2
  kubectl delete validatingwebhookconfiguration cnpg-validating-webhook-configuration --ignore-not-found >&2
  kubectl delete clusterrolebinding cnpg-cloudnative-pg --ignore-not-found >&2
  kubectl delete clusterrole cnpg-cloudnative-pg cnpg-cloudnative-pg-edit cnpg-cloudnative-pg-view --ignore-not-found >&2
  for crd in $(kubectl get crd -o name 2>/dev/null | grep '\.postgresql\.cnpg\.io$' || true); do
    kubectl delete "$crd" --ignore-not-found --wait=true --timeout=3m >&2 || true
  done
  if kubectl get namespace "$ns" >/dev/null 2>&1; then
    kubectl delete namespace "$ns" --wait=false >&2
    end=$((SECONDS + 120))
    while kubectl get namespace "$ns" >/dev/null 2>&1; do
      if (( SECONDS >= end )); then
        kubectl delete pods --all -n "$ns" --force --grace-period=0 >&2 || true
        end=$((SECONDS + 480))
        until ! kubectl get namespace "$ns" >/dev/null 2>&1; do
          (( SECONDS >= end )) && { log "the namespace ${ns} did not go away"; return 1; }
          sleep 2
        done
        break
      fi
      sleep 2
    done
  fi
  return 0
}

# delete_cnpg_clusters: deletes every custom resource of the type Cluster (postgresql.cnpg.io) in every namespace and waits until the
# Cluster objects, and the pods and volume claims they own, are gone. The operator must still be running: it is what finishes the deletion.
# A namespace that still holds a Cluster and its volume claims does not finish terminating after the operator is removed (S179), so
# call this before deleting a namespace that may hold one. Safe to run when the type or the operator is not there (returns 0).
# Added by m31 (S179).
delete_cnpg_clusters() {
  kubectl get crd clusters.postgresql.cnpg.io >/dev/null 2>&1 || return 0
  kubectl delete clusters.postgresql.cnpg.io --all --all-namespaces --wait=true --timeout=5m >&2 || true
  local end=$((SECONDS + 600))
  while [[ -n "$(kubectl get clusters.postgresql.cnpg.io --all-namespaces -o name 2>/dev/null)" \
        || -n "$(kubectl get pods,pvc --all-namespaces -l cnpg.io/cluster -o name 2>/dev/null)" ]]; do
    if (( SECONDS >= end )); then log "the database clusters or their pods and volume claims are still there"; return 1; fi
    sleep 2
  done
  return 0
}
