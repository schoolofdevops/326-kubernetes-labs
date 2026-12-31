#!/usr/bin/env bash
# Module 26 starting state: the lab cluster k8s-lab runs (four nodes) and the whole application runs in the namespace instavote with its
# three ClusterIP Services (queue, database, web front end), as module 25 ended: checkpoint m26. Nothing of module 26 exists yet: no NodePort
# or LoadBalancer Service, no alias, no MetalLB (the lab installs it). Whatever module 26 or an earlier run of this module left (Services, demo
# Deployments, MetalLB and its address pool) is removed: the namespace instavote is deleted first, then MetalLB when it is installed. The images
# of MetalLB are pulled into the nodes now (they come from quay.io and are slow on some networks), so that the lab's install is quick.
# It also works from nothing: no cluster, no images. Safe to run twice: a second run starts the module again from the beginning.
# Usage: setup.sh [--help]
# Exit codes: 0 ready, 1 ran correctly but the state is not as expected, 2 wrong call or the machine cannot run it.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../tools/lib.sh"

case "${1:-}" in
  "") ;;
  --help|-h)
    echo "Usage: setup.sh"
    echo "Makes sure the lab cluster, the images (vote v3, worker v1, ${POSTGRES_IMAGE}, ${REDIS_IMAGE}, ${JOB_IMAGE}, the two MetalLB images) and the application of module 26's start exist in the namespace instavote."
    echo "It deletes the namespace instavote first when it exists (which removes what an earlier run of this module made), removes MetalLB when it is installed,"
    echo "and applies labs/app/checkpoints/m26 (the application with its three ClusterIP Services). Safe to run twice."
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
log "pulling ${REDIS_IMAGE}, ${POSTGRES_IMAGE}, ${JOB_IMAGE} and the application images into the nodes"
prepull_images "$REDIS_IMAGE" "$POSTGRES_IMAGE" "$JOB_IMAGE" "$METALLB_CONTROLLER_IMAGE" "$METALLB_SPEAKER_IMAGE" "localhost:${REGISTRY_PORT}/instavote/vote:v3" "localhost:${REGISTRY_PORT}/instavote/worker:v1"
# The lab sends requests from a throwaway container on the kind network (it works on every platform): have its image on your machine.
docker image inspect "$JOB_IMAGE" >/dev/null 2>&1 || docker pull -q "$JOB_IMAGE" >/dev/null

if [[ -n "$(kubectl get deployment,service,pod -n default -l app -o name 2>/dev/null)" ]]; then
  log "removing the objects labelled app that earlier modules left in the namespace default"
  kubectl delete deployment,service,pod -l app -n default --ignore-not-found --wait=true --timeout=3m >&2 || true
  wait_for 180 "the old objects labelled app to go away" bash -c '[[ -z "$(kubectl get deployment,service,pod -n default -l app -o name)" ]]'
fi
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
  "$here/../platform/metallb/install.sh" remove >&2 || die 1 "MetalLB did not go away"
fi
log "applying the application as module 26 starts: checkpoint m26 with its three Services"
# A new namespace gets its default ServiceAccount a moment after it exists (S50): create it first and wait for the account.
kubectl apply -f "$here/../app/checkpoints/m26/namespace-instavote.yaml" >&2
wait_for 60 "the default ServiceAccount in instavote" kubectl get serviceaccount default -n instavote
apply_checkpoint_secrets_first "$here/../app/checkpoints/m26"
kubectl rollout status deployment/db -n instavote --timeout=3m >&2 || die 1 "the Deployment db did not become ready"
kubectl rollout status deployment/redis -n instavote --timeout=3m >&2 || die 1 "the Deployment redis did not become ready"
kubectl rollout status deployment/vote -n instavote --timeout=3m >&2 || die 1 "the Deployment vote did not become ready"
kubectl wait --for=condition=Ready pod/worker -n instavote --timeout=3m >&2 || die 1 "the Pod worker did not become ready"
wait_for 120 "the database to answer a query" db_answers
echo "module 26 is ready: cluster ${LAB_CLUSTER} with $(kubectl get nodes --no-headers | wc -l | tr -d ' ') nodes, the application in the instavote namespace with $(kubectl get services -n instavote --no-headers 2>/dev/null | wc -l | tr -d ' ') Services (all ClusterIP)"
echo "current context: $(kubectl config current-context)"
