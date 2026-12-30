#!/usr/bin/env bash
# Module 19 starting state: the lab cluster k8s-lab runs (four nodes) and the application as module 18 ends runs in the namespace
# instavote: Deployment vote (three pods, tag v3), the queue, the database (with the table votes the worker creates) and the Pod
# worker. No Job exists yet. Anything module 17 left on the nodes (the per-node agent, its label, its taint, the extra node) is removed.
# Safe to run twice: a second run starts the module again from the beginning.
# Usage: setup.sh [--help]
# Exit codes: 0 ready, 1 ran correctly but the state is not as expected, 2 wrong call or the machine cannot run it.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../tools/lib.sh"

case "${1:-}" in
  "") ;;
  --help|-h)
    echo "Usage: setup.sh"
    echo "Makes sure the lab cluster, the images (vote v3, worker v1, ${POSTGRES_IMAGE} and ${JOB_IMAGE}) and the application of module 19's start exist in the namespace instavote."
    echo "It removes what module 17 may have left behind (when module 18 was skipped) (the node label lab.local/node-agent, the taint lab.local/maintenance and the extra node), deletes the namespace first when it exists (which removes the Jobs, the per-node agent and the database data of module 18) and applies labs/app/checkpoints/m19. Safe to run twice."
    exit 0 ;;
  *) die 2 "unknown argument: $1 (try --help)" ;;
esac

votes_table_exists() {
  [[ "$(kubectl exec -n instavote deploy/db -- psql -U "$LAB_DB_USER" -d "$LAB_DB_NAME" -tAc "select to_regclass('public.votes') is not null" 2>/dev/null)" == t ]]
}

need_docker; need_tool curl; need_tool jq "needed to read the registry's tag list"; need_kind; need_kubectl
"$here/../tools/cluster.sh" create >&2
require_context "$LAB_CLUSTER"
"$here/../tools/images.sh" build vote v3 >&2
"$here/../tools/images.sh" build worker v1 >&2
log "pulling ${REDIS_IMAGE}, ${POSTGRES_IMAGE}, the web front end and ${JOB_IMAGE} into the nodes"
prepull_images "$REDIS_IMAGE" "$POSTGRES_IMAGE" "localhost:${REGISTRY_PORT}/instavote/vote:v3" "$JOB_IMAGE"

# What module 17 may have left: its extra node, the label on the nodes and the taint (the DaemonSet goes with the namespace below).
if [[ -x "$here/../m17/optional/add-node.sh" ]]; then
  log "removing the extra node module 17's optional section adds, if an earlier run left it"
  "$here/../m17/optional/add-node.sh" remove >&2
fi
log "removing the node label and the taint module 17's lab uses, if an earlier run left them"
kubectl label nodes --all lab.local/node-agent- >/dev/null 2>&1 || true
kubectl taint nodes --all lab.local/maintenance- >/dev/null 2>&1 || true

if [[ -n "$(kubectl get deployment,service,pod -n default -l app -o name 2>/dev/null)" ]]; then
  log "removing the objects labelled app that earlier modules left in the namespace default"
  kubectl delete deployment,service,pod -l app -n default --ignore-not-found --wait=true --timeout=3m >&2 || true
  wait_for 180 "the old objects labelled app to go away" bash -c '[[ -z "$(kubectl get deployment,service,pod -n default -l app -o name)" ]]'
fi
if kubectl get namespace instavote >/dev/null 2>&1; then
  log "removing the namespace instavote left by an earlier run"
  kubectl delete namespace instavote --wait=true --timeout=3m >&2 || die 1 "the namespace instavote did not go away"
fi
log "applying the application as module 19 starts"
# A new namespace gets its default ServiceAccount a moment after it exists (S50): create it first and wait for the account.
kubectl apply -f "$here/../app/checkpoints/m19/namespace-instavote.yaml" >&2
wait_for 60 "the default ServiceAccount in instavote" kubectl get serviceaccount default -n instavote
apply_checkpoint "$here/../app/checkpoints/m19"
kubectl rollout status deployment/vote -n instavote --timeout=3m >&2 || die 1 "the Deployment vote did not become ready"
kubectl wait --for=condition=Ready pod/worker -n instavote --timeout=3m >&2 || die 1 "the Pod worker did not become ready"
# The worker creates the table votes when its program starts; the Jobs of this module work on it, so wait for it.
wait_for 120 "the table votes in the database" votes_table_exists
echo "module 19 is ready: cluster ${LAB_CLUSTER} with $(kubectl get nodes --no-headers | wc -l | tr -d ' ') nodes, Deployment vote with $(kubectl get deployment vote -n instavote -o jsonpath='{.status.readyReplicas}') ready pods, the Pod worker and the database table votes in the instavote namespace"
echo "current context: $(kubectl config current-context)"
