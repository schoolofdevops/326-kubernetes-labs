#!/usr/bin/env bash
# Module 25 starting state: the lab cluster k8s-lab runs (four nodes) and the application runs in the namespace instavote WITHOUT its three
# Services: Deployment vote (three pods, tag v3, running but not ready), the queue (Deployment redis), the database (Deployment db) and the
# Pod worker (waiting in its init container for the name db). Everything else is as module 24 ended (ConfigMaps, the Secret db-credentials,
# the checksum annotation on vote). The learner writes the Services (service-redis, service-db, service-vote) in the lab.
# Whatever module 25 or an earlier run of this module left in the namespace (Services, demo Deployments) goes with the namespace, which
# is deleted first. The reloader of module 24's optional section (Helm release reloader in the namespace reloader) is removed too. It also
# works from nothing: no cluster, no images. Safe to run twice: a second run starts the module again from the beginning.
# Usage: setup.sh [--help]
# Exit codes: 0 ready, 1 ran correctly but the state is not as expected, 2 wrong call or the machine cannot run it.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../tools/lib.sh"

case "${1:-}" in
  "") ;;
  --help|-h)
    echo "Usage: setup.sh"
    echo "Makes sure the lab cluster, the images (vote v3, worker v1, ${POSTGRES_IMAGE}, ${REDIS_IMAGE}, ${JOB_IMAGE}) and the application of module 25's start exist in the namespace instavote."
    echo "The application starts without its Services: you write them in the lab. It removes the reloader of module 24 (Helm release ${RELOADER_RELEASE}) when it is there,"
    echo "deletes the namespace first when it exists (which removes what module 24 or an earlier run of this module made) and applies labs/app/checkpoints/m25 without service-*.yaml. Safe to run twice."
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
three_vote_pods_run() {
  [[ "$(kubectl get pods -n instavote -l app.kubernetes.io/name=vote -o json | jq '[.items[] | select(.metadata.deletionTimestamp == null and .status.phase == "Running")] | length')" -ge 3 ]]
}

need_docker; need_tool curl; need_tool jq "needed to read the registry's tag list"; need_kind; need_kubectl
"$here/../tools/cluster.sh" create >&2
require_context "$LAB_CLUSTER"
"$here/../tools/images.sh" build vote v3 >&2
"$here/../tools/images.sh" build worker v1 >&2
log "pulling ${REDIS_IMAGE}, ${POSTGRES_IMAGE}, ${JOB_IMAGE} and the application images into the nodes"
prepull_images "$REDIS_IMAGE" "$POSTGRES_IMAGE" "$JOB_IMAGE" "localhost:${REGISTRY_PORT}/instavote/vote:v3" "localhost:${REGISTRY_PORT}/instavote/worker:v1"

# The reloader of module 24's optional section lives in its own namespace and is not part of the application: remove it when it is there.
if command -v helm >/dev/null 2>&1 && helm status "$RELOADER_RELEASE" -n "$RELOADER_NAMESPACE" >/dev/null 2>&1; then
  log "removing the reloader (Helm release ${RELOADER_RELEASE}) left by an earlier run"
  helm uninstall "$RELOADER_RELEASE" -n "$RELOADER_NAMESPACE" >&2 || log "could not uninstall the reloader; continuing"
fi
if kubectl get namespace "$RELOADER_NAMESPACE" >/dev/null 2>&1; then
  kubectl delete namespace "$RELOADER_NAMESPACE" --wait=true --timeout=5m >&2 || die 1 "the namespace ${RELOADER_NAMESPACE} did not go away"
fi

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
log "applying the application as module 25 starts: the checkpoint without its Services"
# A new namespace gets its default ServiceAccount a moment after it exists (S50): create it first and wait for the account.
kubectl apply -f "$here/../app/checkpoints/m25/namespace-instavote.yaml" >&2
wait_for 60 "the default ServiceAccount in instavote" kubectl get serviceaccount default -n instavote
# The Services are the lab's work: apply every file of the checkpoint except service-*.yaml. The Secret goes in before the workloads (S114).
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
for f in "$here"/../app/checkpoints/m25/*.yaml; do
  case "$(basename "$f")" in service-*) ;; *) cp "$f" "$work/" ;; esac
done
apply_checkpoint_secrets_first "$work"
kubectl rollout status deployment/db -n instavote --timeout=3m >&2 || die 1 "the Deployment db did not become ready"
kubectl rollout status deployment/redis -n instavote --timeout=3m >&2 || die 1 "the Deployment redis did not become ready"
wait_for 180 "three vote pods to be running (they stay not ready until the queue has a Service)" three_vote_pods_run
wait_for 120 "the database to answer a query" db_answers
echo "module 25 is ready: cluster ${LAB_CLUSTER} with $(kubectl get nodes --no-headers | wc -l | tr -d ' ') nodes, the application in the instavote namespace with $(kubectl get services -n instavote --no-headers 2>/dev/null | wc -l | tr -d ' ') Services"
echo "current context: $(kubectl config current-context)"
