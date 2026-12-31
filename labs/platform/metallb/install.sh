#!/usr/bin/env bash
# Installs MetalLB (pinned in labs/versions.env) into the namespace metallb-system of the lab cluster and gives it an address pool taken from
# the subnet of the Docker network "kind". Used by labs/m26/setup.sh and by every later module that needs a Service of type LoadBalancer.
# Safe to run twice. "remove" deletes MetalLB (its pool, its Services' addresses and the namespace).
# Usage: install.sh [install|remove|range]    (range prints the pool range and changes nothing)
# Exit codes: 0 done, 1 ran correctly but MetalLB did not become ready, 2 wrong call or the machine cannot run it.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"

# pool_range: print a range of 51 addresses at the top of the kind network's IPv4 subnet (x.y.255.200-x.y.255.250 for a /16, x.y.z.200-x.y.z.250 for a /24).
pool_range() {
  local cidr base prefix a b c
  cidr="$(docker network inspect kind -f '{{range .IPAM.Config}}{{println .Subnet}}{{end}}' 2>/dev/null | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+/[0-9]+$' | head -1 || true)"
  [[ -n "$cidr" ]] || die 2 "the Docker network 'kind' has no IPv4 subnet (create the cluster first: labs/tools/cluster.sh create)"
  base="${cidr%/*}"; prefix="${cidr#*/}"
  IFS=. read -r a b c _ <<<"$base"
  if (( prefix == 16 )); then echo "${a}.${b}.255.200-${a}.${b}.255.250"
  elif (( prefix == 24 )); then echo "${a}.${b}.${c}.200-${a}.${b}.${c}.250"
  else die 2 "the kind network is ${cidr}; this script handles a /16 or a /24 (edit labs/platform/metallb/pool.yaml by hand for another size)"; fi
}

case "${1:-install}" in
  --help|-h) echo "Usage: install.sh [install|remove|range]"; exit 0 ;;
  range) need_docker; pool_range; exit 0 ;;
  remove)
    need_kubectl; require_context "$LAB_CLUSTER"
    kubectl delete -f "$METALLB_MANIFEST_URL" --ignore-not-found --wait=true --timeout=3m >&2 || die 1 "MetalLB did not go away"
    exit 0 ;;
  install) ;;
  *) die 2 "unknown argument: $1 (try --help)" ;;
esac

need_docker; need_kubectl; require_context "$LAB_CLUSTER"
range="$(pool_range)"
log "installing MetalLB ${METALLB_VERSION} (pool ${range})"
prepull_images "$METALLB_CONTROLLER_IMAGE" "$METALLB_SPEAKER_IMAGE"
kubectl apply -f "$METALLB_MANIFEST_URL" >&2
kubectl rollout status deployment/controller -n "$METALLB_NAMESPACE" --timeout=3m >&2 || die 1 "the MetalLB controller did not become ready"
kubectl rollout status daemonset/speaker -n "$METALLB_NAMESPACE" --timeout=3m >&2 || die 1 "the MetalLB speakers did not become ready"
# The controller's admission webhook may answer a moment after the rollout finished: apply the pool until it is accepted.
rendered="$(mktemp)"; trap 'rm -f "$rendered"' EXIT
sed "s#__POOL_RANGE__#${range}#" "$here/pool.yaml" > "$rendered"
wait_for 120 "MetalLB to accept the address pool" kubectl apply -f "$rendered"
kubectl apply -f "$rendered" >&2
echo "metallb ${METALLB_VERSION} ready: pool lab-pool ${range}"
