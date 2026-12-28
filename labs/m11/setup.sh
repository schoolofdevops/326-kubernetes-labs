#!/usr/bin/env bash
# Module 11 starting state: the lab cluster k8s-lab runs (four nodes) and the application as module 10 ends runs in the
# namespace instavote: Deployment vote (three pods, tag v3, no probes), the queue, the database and the Pod worker. Safe to run twice: a second run starts the module again from the beginning.
# Usage: setup.sh [--help]
# Exit codes: 0 ready, 1 ran correctly but the state is not as expected, 2 wrong call or the machine cannot run it.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../tools/lib.sh"

case "${1:-}" in
  "") ;;
  --help|-h)
    echo "Usage: setup.sh"
    echo "Makes sure the lab cluster, the images and the application of module 11's end exist in the namespace instavote."
    echo "It deletes the namespace first when it exists and applies labs/app/checkpoints/m11. Safe to run twice."
    exit 0 ;;
  *) die 2 "unknown argument: $1 (try --help)" ;;
esac

need_docker; need_tool curl; need_tool jq "needed to read the registry's tag list"; need_kind; need_kubectl
"$here/../tools/cluster.sh" create >&2
require_context "$LAB_CLUSTER"
"$here/../tools/images.sh" build vote v3 >&2
"$here/../tools/images.sh" build worker v1 >&2
# The queue and the database start with the application; their images are pulled now so that the lab does not wait on a download.
log "pulling ${REDIS_IMAGE} and ${POSTGRES_IMAGE} into the worker nodes"
prepull_images "$REDIS_IMAGE" "$POSTGRES_IMAGE"

# Return to the start of the lab: nothing of an earlier run stays behind. The application of modules 4 to 8 (label app, namespace
# default) is the application's own and goes too; objects without that label are left alone.
if [[ -n "$(kubectl get deployment,service,pod -n default -l app -o name 2>/dev/null)" ]]; then
  log "removing the objects labelled app that earlier modules left in the namespace default"
  kubectl delete deployment,service,pod -l app -n default --ignore-not-found --wait=true --timeout=3m >&2 || true
  wait_for 180 "the old objects labelled app to go away" bash -c '[[ -z "$(kubectl get deployment,service,pod -n default -l app -o name)" ]]'
fi
if kubectl get namespace instavote >/dev/null 2>&1; then
  log "removing the namespace instavote left by an earlier run"
  kubectl delete namespace instavote --wait=true --timeout=3m >&2 || die 1 "the namespace instavote did not go away"
fi
log "applying the application as module 11 starts"
# A new namespace gets its default ServiceAccount a moment after it exists; a Pod created before that is refused. Create
# the namespace first and wait for the account (found on the first run of this script).
kubectl apply -f "$here/../app/checkpoints/m11/namespace-instavote.yaml" >&2
wait_for 60 "the default ServiceAccount in instavote" kubectl get serviceaccount default -n instavote
apply_checkpoint "$here/../app/checkpoints/m11"
kubectl rollout status deployment/vote -n instavote --timeout=3m >&2 || die 1 "the Deployment vote did not become ready"
kubectl wait --for=condition=Ready pod/worker -n instavote --timeout=3m >&2 || die 1 "the Pod worker did not become ready"
echo "module 11 is ready: cluster ${LAB_CLUSTER} with $(kubectl get nodes --no-headers | wc -l | tr -d ' ') nodes, Deployment vote with $(kubectl get deployment vote -n instavote -o jsonpath='{.status.readyReplicas}') ready pods and the Pod worker in the instavote namespace"
echo "current context: $(kubectl config current-context)"
