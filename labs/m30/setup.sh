#!/usr/bin/env bash
# Module 30 starting state: the lab cluster k8s-lab runs (four nodes) and the application runs in the namespace instavote as module 29 ended
# (checkpoint m30): five Deployments (web front end, queue, database, worker, results page) with their ConfigMaps, the Secret and the four ClusterIP
# Services. Whatever module 29, module 30 or an earlier run left is removed: the namespaces instavote, instavote-staging and instavote-two are deleted
# first (this also removes the Helm release of module 29 with its volume, and every custom resource this module made, while the operator is still
# running to clean up after them), then the CloudNativePG operator of this module (its Helm release, webhooks, cluster roles, the eleven custom
# resource definitions and the namespace cnpg-system), the Helm repository entries of modules 29 and 30, MetalLB when it is installed, and the
# CoreDNS changes of module 28. The images vote v3, worker v1 and result v1 are built and pushed when the registry lacks them; the operator's image
# and the PostgreSQL image it runs are pulled into the nodes. Nothing here needs a Helm repository.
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
    echo "Makes sure the lab cluster, the images (vote v3, worker v1, result v1, ${POSTGRES_IMAGE}, ${M30_OPERATOR_IMAGE}, ${M30_POSTGRES_IMAGE}, ${REDIS_IMAGE}, ${JOB_IMAGE}) and the application of module 30's start exist in the namespace instavote."
    echo "It deletes the namespaces instavote, instavote-staging and instavote-two first (which removes what an earlier run made, including the Helm release pgdb and every custom resource of the operator), removes the operator (release, webhooks, cluster roles, custom resource definitions, namespace cnpg-system), the Helm repository entries groundhog and cnpg,"
    echo "MetalLB and the default Corefile changes, and applies labs/app/checkpoints/m30 (all five services, the worker as a Deployment). Safe to run twice."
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
"$here/../tools/images.sh" build result v1 >&2
log "pulling ${REDIS_IMAGE}, ${POSTGRES_IMAGE}, ${JOB_IMAGE} and the application images into the nodes"
prepull_images "$REDIS_IMAGE" "$POSTGRES_IMAGE" "$M30_OPERATOR_IMAGE" "$M30_POSTGRES_IMAGE" "$JOB_IMAGE" "localhost:${REGISTRY_PORT}/instavote/vote:v3" "localhost:${REGISTRY_PORT}/instavote/worker:v1" "localhost:${REGISTRY_PORT}/instavote/result:v1"

if [[ -n "$(kubectl get deployment,service,pod -n default -l app -o name 2>/dev/null)" ]]; then
  log "removing the objects labelled app that earlier modules left in the namespace default"
  kubectl delete deployment,service,pod -l app -n default --ignore-not-found --wait=true --timeout=3m >&2 || true
  wait_for 180 "the old objects labelled app to go away" bash -c '[[ -z "$(kubectl get deployment,service,pod -n default -l app -o name)" ]]'
fi
for extra_ns in instavote-staging instavote-two; do
  if kubectl get namespace "$extra_ns" >/dev/null 2>&1; then
    log "removing the namespace ${extra_ns} left by an earlier run"
    kubectl delete namespace "$extra_ns" --wait=false >&2
    if ! wait_for_gone 120 namespace "$extra_ns"; then
      kubectl delete pods --all -n "$extra_ns" --force --grace-period=0 >&2 || true
      wait_for_gone 480 namespace "$extra_ns" || die 1 "the namespace ${extra_ns} did not go away"
    fi
  fi
done
# The Helm repository entries of modules 29 and 30 are local state on the learner's machine: remove them when they are there (nothing here depends on them).
if command -v helm >/dev/null 2>&1; then
  helm repo remove "$M29_CHART_REPO_NAME" >/dev/null 2>&1 || true
  helm repo remove "$M30_CHART_REPO_NAME" >/dev/null 2>&1 || true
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
# The operator of this module: removed after the namespace instavote (its custom resources went with the namespace while the operator ran).
# The chart keeps its custom resource definitions on uninstall, so the function removes them too (S173).
log "removing the CloudNativePG operator left by an earlier run, when it is there"
remove_cnpg_operator || die 1 "the operator's namespace did not go away"
# MetalLB is the lab's add-on and lives in its own namespace: remove it when it is there, after the Services that used it are gone.
if kubectl get namespace "$METALLB_NAMESPACE" >/dev/null 2>&1; then
  log "removing MetalLB left by an earlier run"
  "$here/../platform/metallb/install.sh" remove >&2 || {
    log "MetalLB is still terminating: removing its pods with --force"
    kubectl delete pods --all -n "$METALLB_NAMESPACE" --force --grace-period=0 >&2 || true
    wait_for_gone 300 namespace "$METALLB_NAMESPACE" || die 1 "MetalLB did not go away"
  }
fi
log "applying the application as module 30 starts: checkpoint m30"
# A new namespace gets its default ServiceAccount a moment after it exists (S50): create it first and wait for the account.
kubectl apply -f "$here/../app/checkpoints/m30/namespace-instavote.yaml" >&2
wait_for 60 "the default ServiceAccount in instavote" kubectl get serviceaccount default -n instavote
apply_checkpoint_secrets_first "$here/../app/checkpoints/m30"
kubectl rollout status deployment/db -n instavote --timeout=3m >&2 || die 1 "the Deployment db did not become ready"
kubectl rollout status deployment/redis -n instavote --timeout=3m >&2 || die 1 "the Deployment redis did not become ready"
kubectl rollout status deployment/result -n instavote --timeout=3m >&2 || die 1 "the Deployment result did not become ready"
kubectl rollout status deployment/worker -n instavote --timeout=3m >&2 || die 1 "the Deployment worker did not become ready"
kubectl rollout status deployment/vote -n instavote --timeout=3m >&2 || die 1 "the Deployment vote did not become ready"
wait_for 120 "the database to answer a query" db_answers
echo "module 30 is ready: cluster ${LAB_CLUSTER} with $(kubectl get nodes --no-headers | wc -l | tr -d ' ') nodes, all five services of the application in the namespace instavote (no operator yet)"
echo "current context: $(kubectl config current-context)"
