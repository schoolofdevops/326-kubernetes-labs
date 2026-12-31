#!/usr/bin/env bash
# Module 27 starting state: the lab cluster k8s-lab runs (four nodes) and the whole application runs in the namespace instavote as module 26 ended:
# checkpoint m27 (equal to checkpoint m26). Nothing of module 27 exists yet: no debug pod, no namespace instavote-staging, CoreDNS runs with its
# default Corefile. Whatever module 26, module 27 or an earlier run left is removed: the namespaces instavote and instavote-staging are deleted first
# (which also removes the Services vote-nodeport and vote-lb), then MetalLB when it is installed (module 27 needs no load balancer and must not leave
# node port 30080 or an address pool behind), the CoreDNS ConfigMap is set back to the default Corefile when an earlier run changed it, and the optional
# section's DNS server in kube-system is removed. Safe to run twice: a second run starts the module again from the beginning.
# Usage: setup.sh [--help]
# Exit codes: 0 ready, 1 ran correctly but the state is not as expected, 2 wrong call or the machine cannot run it.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../tools/lib.sh"

case "${1:-}" in
  "") ;;
  --help|-h)
    echo "Usage: setup.sh"
    echo "Makes sure the lab cluster, the images (vote v3, worker v1, ${POSTGRES_IMAGE}, ${REDIS_IMAGE}, ${JOB_IMAGE}, the two MetalLB images) and the application of module 27's start exist in the namespace instavote."
    echo "It deletes the namespace instavote first when it exists (which removes what an earlier run of this module made), removes MetalLB, the staging namespace and the default Corefile changes,"
    echo "and applies labs/app/checkpoints/m27 (the application with its three ClusterIP Services). Safe to run twice."
    exit 0 ;;
  *) die 2 "unknown argument: $1 (try --help)" ;;
esac

db_answers() {
  [[ "$(kubectl exec -n instavote deploy/db -- psql -U "$LAB_DB_USER" -d "$LAB_DB_NAME" -tAc 'select 1' 2>/dev/null)" == 1 ]]
}
# wait_for_gone <seconds> <kind> <name>: succeeds when the object is gone, fails when the time is up (no exit).
wait_for_gone() {
  local end=$((SECONDS + $1))
  while kubectl get "$2" "$3" >/dev/null 2>&1; do
    (( SECONDS >= end )) && return 1
    sleep 2
  done
}

need_docker; need_tool curl; need_tool jq "needed to read the registry's tag list"; need_kind; need_kubectl
"$here/../tools/cluster.sh" create >&2
require_context "$LAB_CLUSTER"
"$here/../tools/images.sh" build vote v3 >&2
"$here/../tools/images.sh" build worker v1 >&2
log "pulling ${REDIS_IMAGE}, ${POSTGRES_IMAGE}, ${JOB_IMAGE}, ${DNS_DEBUG_IMAGE} and the application images into the nodes"
prepull_images "$REDIS_IMAGE" "$POSTGRES_IMAGE" "$JOB_IMAGE" "$DNS_DEBUG_IMAGE" "$COREDNS_IMAGE" "localhost:${REGISTRY_PORT}/instavote/vote:v3" "localhost:${REGISTRY_PORT}/instavote/worker:v1"

if [[ -n "$(kubectl get deployment,service,pod -n default -l app -o name 2>/dev/null)" ]]; then
  log "removing the objects labelled app that earlier modules left in the namespace default"
  kubectl delete deployment,service,pod -l app -n default --ignore-not-found --wait=true --timeout=3m >&2 || true
  wait_for 180 "the old objects labelled app to go away" bash -c '[[ -z "$(kubectl get deployment,service,pod -n default -l app -o name)" ]]'
fi
if kubectl get namespace instavote-staging >/dev/null 2>&1; then
  log "removing the namespace instavote-staging left by an earlier run"
  kubectl delete namespace instavote-staging --wait=false >&2
  if ! wait_for_gone 120 namespace instavote-staging; then
    kubectl delete pods --all -n instavote-staging --force --grace-period=0 >&2 || true
    wait_for_gone 480 namespace instavote-staging || die 1 "the namespace instavote-staging did not go away"
  fi
fi
# The optional stub-domain section starts a DNS server in kube-system and edits the CoreDNS ConfigMap: put both back (kind's CoreDNS is shared by every module).
kubectl delete deployment,service,configmap -n kube-system -l app.kubernetes.io/name=corp-dns --ignore-not-found >&2
corefile_is_default() { [[ "$(kubectl get configmap coredns -n kube-system -o jsonpath='{.data.Corefile}')" == "$(cat "$here/optional/Corefile.default")" ]]; }
if ! corefile_is_default; then
  log "putting the default Corefile back into the CoreDNS ConfigMap"
  kubectl get configmap coredns -n kube-system -o json | jq --rawfile c "$here/optional/Corefile.default" '.data.Corefile = $c' | kubectl replace -f - >&2
  kubectl rollout restart deployment/coredns -n kube-system >&2
fi
kubectl rollout status deployment/coredns -n kube-system --timeout=3m >&2 || die 1 "CoreDNS did not become ready"
if kubectl get namespace instavote >/dev/null 2>&1; then
  log "removing the namespace instavote left by an earlier run (it takes any Service and demo object with it)"
  kubectl delete namespace instavote --wait=false >&2
  # A pod can stay in Terminating when the container runtime on a busy machine times out while it stops a container. After two
  # minutes the pods are removed from the API with --force (the runtime clears the containers later); then the namespace can finish.
  if ! wait_for_gone 120 namespace instavote; then
    log "the namespace is still terminating: removing its pods with --force"
    kubectl delete pods --all -n instavote --force --grace-period=0 >&2 || true
    wait_for_gone 480 namespace instavote || die 1 "the namespace instavote did not go away"
  fi
fi
# MetalLB is the lab's add-on and lives in its own namespace: remove it when it is there, after the Services that used it are gone.
if kubectl get namespace "$METALLB_NAMESPACE" >/dev/null 2>&1; then
  log "removing MetalLB left by an earlier run"
  "$here/../platform/metallb/install.sh" remove >&2 || {
    log "MetalLB is still terminating: removing its pods with --force"
    kubectl delete pods --all -n "$METALLB_NAMESPACE" --force --grace-period=0 >&2 || true
    wait_for_gone 300 namespace "$METALLB_NAMESPACE" || die 1 "MetalLB did not go away"
  }
fi
log "applying the application as module 27 starts: checkpoint m27"
# A new namespace gets its default ServiceAccount a moment after it exists (S50): create it first and wait for the account.
kubectl apply -f "$here/../app/checkpoints/m27/namespace-instavote.yaml" >&2
wait_for 60 "the default ServiceAccount in instavote" kubectl get serviceaccount default -n instavote
apply_checkpoint_secrets_first "$here/../app/checkpoints/m27"
kubectl rollout status deployment/db -n instavote --timeout=3m >&2 || die 1 "the Deployment db did not become ready"
kubectl rollout status deployment/redis -n instavote --timeout=3m >&2 || die 1 "the Deployment redis did not become ready"
kubectl rollout status deployment/vote -n instavote --timeout=3m >&2 || die 1 "the Deployment vote did not become ready"
kubectl wait --for=condition=Ready pod/worker -n instavote --timeout=3m >&2 || die 1 "the Pod worker did not become ready"
wait_for 120 "the database to answer a query" db_answers
echo "module 27 is ready: cluster ${LAB_CLUSTER} with $(kubectl get nodes --no-headers | wc -l | tr -d ' ') nodes, the application in the instavote namespace with 3 Services, CoreDNS with its default Corefile"
echo "current context: $(kubectl config current-context)"
