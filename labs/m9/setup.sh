#!/usr/bin/env bash
# Module 9 starting state: the lab cluster k8s-lab runs (four nodes) and the application of module 8's end runs in the
# default namespace: Deployment vote (three pods, image tag v3, label app: vote), Service vote and Pod worker.
# There is no namespace instavote and no kubectl context named instavote. Safe to run twice.
# Usage: setup.sh [--help]
# Exit codes: 0 ready, 1 ran correctly but the state is not as expected, 2 wrong call or the machine cannot run it.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../tools/lib.sh"

case "${1:-}" in
  "") ;;
  --help|-h)
    echo "Usage: setup.sh"
    echo "Makes sure the lab cluster, the images and the application (in the default namespace, label app) exist,"
    echo "and removes the namespace instavote and the context instavote that this lab creates. Safe to run twice."
    exit 0 ;;
  *) die 2 "unknown argument: $1 (try --help)" ;;
esac

need_docker; need_tool curl; need_tool jq "needed to read the registry's tag list"; need_kind; need_kubectl
"$here/../tools/cluster.sh" create >&2
require_context "$LAB_CLUSTER"
"$here/../tools/images.sh" build vote v3 >&2
"$here/../tools/images.sh" build worker v1 >&2

# Return to the start of the lab: nothing of an earlier run of this lab stays behind.
if kubectl get namespace instavote >/dev/null 2>&1; then
  log "removing the namespace instavote left by an earlier run of this lab"
  kubectl delete namespace instavote --wait=true --timeout=3m >&2 || die 1 "the namespace instavote did not go away"
fi
kubectl config get-contexts -o name | grep -qx instavote && kubectl config delete-context instavote >&2 || true
log "applying the application as module 9 starts: the default namespace, label app"
# Deleting a Deployment and its pods in one command can report a pod that the garbage collector removed first, so the
# delete is followed by a wait until nothing labelled app is left.
kubectl delete deployment,service,pod -l app -n default --ignore-not-found --wait=true --timeout=3m >&2 || true
wait_for 180 "the old objects labelled app to go away" bash -c '[[ -z "$(kubectl get deployment,service,pod -n default -l app -o name)" ]]'
kubectl apply -f "$here/../app/checkpoints/m9/" >&2
kubectl rollout status deployment/vote --timeout=3m >&2 || die 1 "the Deployment vote did not become ready"
kubectl wait --for=condition=Ready pod/worker --timeout=3m >&2 || die 1 "the Pod worker did not become ready"
echo "module 9 is ready: cluster ${LAB_CLUSTER} with $(kubectl get nodes --no-headers | wc -l | tr -d ' ') nodes, Deployment vote with $(kubectl get deployment vote -o jsonpath='{.status.readyReplicas}') ready pods and the Pod worker in the default namespace"
echo "current context: $(kubectl config current-context)"
