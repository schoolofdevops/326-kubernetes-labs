#!/usr/bin/env bash
# Module 17 starting state: the lab cluster k8s-lab runs (four nodes) and the application as module 16 ends runs in the
# namespace instavote: Deployment vote (three pods, tag v3, rolling update strategy written out), the queue, the database and
# the Pod worker. No per-node agent exists yet and no node carries the label or the taint this module uses.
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
    echo "Makes sure the lab cluster, the images (vote v3, worker v1, the agent image ${AGENT_IMAGE_OLD} and ${AGENT_IMAGE}) and the application of module 17's start exist in the namespace instavote."
    echo "It removes the labels, the taint and the extra node this module's lab adds, deletes the namespace first when it exists and applies labs/app/checkpoints/m17. Safe to run twice."
    exit 0 ;;
  *) die 2 "unknown argument: $1 (try --help)" ;;
esac

need_docker; need_tool curl; need_tool jq "needed to read the registry's tag list"; need_kind; need_kubectl
"$here/../tools/cluster.sh" create >&2
require_context "$LAB_CLUSTER"
"$here/../tools/images.sh" build vote v3 >&2
"$here/../tools/images.sh" build worker v1 >&2
log "pulling ${REDIS_IMAGE}, ${POSTGRES_IMAGE}, the web front end and the agent images into the nodes"
prepull_images "$REDIS_IMAGE" "$POSTGRES_IMAGE" "localhost:${REGISTRY_PORT}/instavote/vote:v3" "$AGENT_IMAGE_OLD" "$AGENT_IMAGE"
# prepull_images skips the control plane node; the agent runs there too, so pull its two small images there as well.
for node in $(kind get nodes --name "${LAB_CLUSTER}" 2>/dev/null | grep control-plane); do
  for img in "$AGENT_IMAGE_OLD" "$AGENT_IMAGE"; do
    docker exec "$node" crictl pull "$img" >/dev/null 2>&1 || log "could not pull ${img} into ${node}; the kubelet will pull it later"
  done
done

# The node this module's optional section adds, if an earlier run left it.
"$here/optional/add-node.sh" remove >&2
log "removing the node label and the taint this module's lab uses, if an earlier run left them"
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
rm -f "$here"/work-*
log "applying the application as module 17 starts"
# A new namespace gets its default ServiceAccount a moment after it exists (S50): create it first and wait for the account.
kubectl apply -f "$here/../app/checkpoints/m17/namespace-instavote.yaml" >&2
wait_for 60 "the default ServiceAccount in instavote" kubectl get serviceaccount default -n instavote
apply_checkpoint "$here/../app/checkpoints/m17"
kubectl rollout status deployment/vote -n instavote --timeout=3m >&2 || die 1 "the Deployment vote did not become ready"
kubectl wait --for=condition=Ready pod/worker -n instavote --timeout=3m >&2 || die 1 "the Pod worker did not become ready"
echo "module 17 is ready: cluster ${LAB_CLUSTER} with $(kubectl get nodes --no-headers | wc -l | tr -d ' ') nodes, Deployment vote with $(kubectl get deployment vote -n instavote -o jsonpath='{.status.readyReplicas}') ready pods and the Pod worker in the instavote namespace"
echo "current context: $(kubectl config current-context)"
