#!/usr/bin/env bash
# Module 10 starting state: the lab cluster k8s-lab runs (four nodes) and the application as module 9 ends runs in the
# namespace instavote: Deployment vote (three pods, tag v3), Service vote and the Pod worker with two plain containers.
# There is no queue and no database yet. Safe to run twice: a second run starts the module again from the beginning.
# Usage: setup.sh [--help]
# Exit codes: 0 ready, 1 ran correctly but the state is not as expected, 2 wrong call or the machine cannot run it.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../tools/lib.sh"

case "${1:-}" in
  "") ;;
  --help|-h)
    echo "Usage: setup.sh"
    echo "Makes sure the lab cluster, the images and the application of module 9's end exist in the namespace instavote."
    echo "It deletes the namespace first when it exists (the queue, the database and the Pod worker of an earlier run"
    echo "of this lab go with it) and applies labs/app/checkpoints/m10. Safe to run twice."
    exit 0 ;;
  *) die 2 "unknown argument: $1 (try --help)" ;;
esac

need_docker; need_tool curl; need_tool jq "needed to read the registry's tag list"; need_kind; need_kubectl
"$here/../tools/cluster.sh" create >&2
require_context "$LAB_CLUSTER"
"$here/../tools/images.sh" build vote v3 >&2
"$here/../tools/images.sh" build worker v1 >&2
# The lab starts a queue and a database later; their images are pulled now so that the lab does not wait on a download.
log "pulling ${REDIS_IMAGE} and ${POSTGRES_IMAGE} into the worker nodes"
prepull_images "$REDIS_IMAGE" "$POSTGRES_IMAGE"

# Return to the start of the lab: nothing of an earlier run stays behind.
if kubectl get namespace instavote >/dev/null 2>&1; then
  log "removing the namespace instavote left by an earlier run"
  kubectl delete namespace instavote --wait=true --timeout=3m >&2 || die 1 "the namespace instavote did not go away"
fi
log "applying the application as module 10 starts"
apply_checkpoint "$here/../app/checkpoints/m10"
kubectl rollout status deployment/vote -n instavote --timeout=3m >&2 || die 1 "the Deployment vote did not become ready"
kubectl wait --for=condition=Ready pod/worker -n instavote --timeout=3m >&2 || die 1 "the Pod worker did not become ready"
echo "module 10 is ready: cluster ${LAB_CLUSTER} with $(kubectl get nodes --no-headers | wc -l | tr -d ' ') nodes, Deployment vote with $(kubectl get deployment vote -n instavote -o jsonpath='{.status.readyReplicas}') ready pods and the Pod worker in the instavote namespace"
echo "current context: $(kubectl config current-context)"
