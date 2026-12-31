#!/usr/bin/env bash
# Module 22 starting state: the lab cluster k8s-lab runs (four nodes) and the application as module 21 ends runs in the namespace
# instavote: Deployment vote (three pods, tag v3, settings from the ConfigMap vote-config), the queue, the database and the Pod worker
# (settings from the ConfigMaps worker-config and db-config), with the database password still a plain lab value in the manifests.
# No Secret exists yet. Whatever module 21 or an earlier run of this module left in the namespace goes with the namespace, which is
# deleted first, and a private registry container of an earlier run (m22-registry) is removed. It also works from nothing: no
# cluster, no images. Safe to run twice: a second run starts the module again from the beginning.
# Usage: setup.sh [--help]
# Exit codes: 0 ready, 1 ran correctly but the state is not as expected, 2 wrong call or the machine cannot run it.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../tools/lib.sh"

case "${1:-}" in
  "") ;;
  --help|-h)
    echo "Usage: setup.sh"
    echo "Makes sure the lab cluster, the images (vote v3, worker v1, ${POSTGRES_IMAGE}, ${REDIS_IMAGE}, ${JOB_IMAGE} and ${HTPASSWD_IMAGE}) and the application of module 22's start exist in the namespace instavote."
    echo "It deletes the namespace first when it exists (which removes what module 21 or an earlier run of this module made), removes the container ${M22_REGISTRY_NAME} of an earlier run and applies labs/app/checkpoints/m22. Safe to run twice."
    exit 0 ;;
  *) die 2 "unknown argument: $1 (try --help)" ;;
esac

db_answers() {
  [[ "$(kubectl exec -n instavote deploy/db -- psql -U "$LAB_DB_USER" -d "$LAB_DB_NAME" -tAc 'select 1' 2>/dev/null)" == 1 ]]
}

need_docker; need_tool curl; need_tool jq "needed to read the registry's tag list"; need_kind; need_kubectl
"$here/../tools/cluster.sh" create >&2
require_context "$LAB_CLUSTER"
"$here/../tools/images.sh" build vote v3 >&2
"$here/../tools/images.sh" build worker v1 >&2
log "pulling ${REDIS_IMAGE}, ${POSTGRES_IMAGE}, ${JOB_IMAGE} and the application images into the nodes"
prepull_images "$REDIS_IMAGE" "$POSTGRES_IMAGE" "$JOB_IMAGE" "localhost:${REGISTRY_PORT}/instavote/vote:v3" "localhost:${REGISTRY_PORT}/instavote/worker:v1"
log "pulling ${HTPASSWD_IMAGE} (it makes the password file of the private registry)"
docker pull -q "$HTPASSWD_IMAGE" >/dev/null || log "could not pull ${HTPASSWD_IMAGE}; registry.sh start will try again"

# A private registry of an earlier run is removed, so that the lab starts it again from the beginning.
"$here/registry.sh" stop >&2

if [[ -n "$(kubectl get deployment,service,pod -n default -l app -o name 2>/dev/null)" ]]; then
  log "removing the objects labelled app that earlier modules left in the namespace default"
  kubectl delete deployment,service,pod -l app -n default --ignore-not-found --wait=true --timeout=3m >&2 || true
  wait_for 180 "the old objects labelled app to go away" bash -c '[[ -z "$(kubectl get deployment,service,pod -n default -l app -o name)" ]]'
fi
if kubectl get namespace instavote >/dev/null 2>&1; then
  log "removing the namespace instavote left by an earlier run"
  kubectl delete namespace instavote --wait=true --timeout=3m >&2 || die 1 "the namespace instavote did not go away"
fi
log "applying the application as module 22 starts"
# A new namespace gets its default ServiceAccount a moment after it exists (S50): create it first and wait for the account.
kubectl apply -f "$here/../app/checkpoints/m22/namespace-instavote.yaml" >&2
wait_for 60 "the default ServiceAccount in instavote" kubectl get serviceaccount default -n instavote
apply_checkpoint "$here/../app/checkpoints/m22"
kubectl rollout status deployment/vote -n instavote --timeout=3m >&2 || die 1 "the Deployment vote did not become ready"
kubectl rollout status deployment/db -n instavote --timeout=3m >&2 || die 1 "the Deployment db did not become ready"
kubectl wait --for=condition=Ready pod/worker -n instavote --timeout=3m >&2 || die 1 "the Pod worker did not become ready"
# The lab replaces the database pod and reads the table votes, so wait until the database answers.
wait_for 120 "the database to answer a query" db_answers
echo "module 22 is ready: cluster ${LAB_CLUSTER} with $(kubectl get nodes --no-headers | wc -l | tr -d ' ') nodes, Deployment vote with $(kubectl get deployment vote -n instavote -o jsonpath='{.status.readyReplicas}') ready pods, the Pod worker and the database in the instavote namespace"
echo "current context: $(kubectl config current-context)"
