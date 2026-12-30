#!/usr/bin/env bash
# Adds one worker node to the lab cluster k8s-lab, or removes it again. kind (v0.33) cannot add a node to a running cluster, so this
# starts a container from the same node image the cluster uses, with the same settings kind gives a worker, and joins it with kubeadm.
# The join token is created inside the control plane container, held in a variable and never printed.
# Usage: add-node.sh add | remove
# Exit codes: 0 done (add: the node is Ready; remove: the node and its container are gone), 1 the node did not become ready, 2 wrong call or the machine cannot run it.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
NODE="${LAB_CLUSTER}-worker4"
CP="${LAB_CLUSTER}-control-plane"

case "${1:-}" in
  add)
    need_docker; need_kubectl
    require_context "$LAB_CLUSTER"
    if kubectl get node "$NODE" >/dev/null 2>&1; then log "node ${NODE} already exists"; exit 0; fi
    docker rm -f "$NODE" >/dev/null 2>&1 || true
    log "starting the container ${NODE} from ${KIND_NODE_IMAGE%%@*}"
    docker run -d --name "$NODE" --hostname "$NODE" --privileged --network kind --cgroupns private --restart on-failure:1 \
      --security-opt seccomp=unconfined --security-opt apparmor=unconfined --security-opt label=disable \
      --tmpfs /tmp --tmpfs /run -v /lib/modules:/lib/modules:ro -v /var \
      --label "io.x-k8s.kind.cluster=${LAB_CLUSTER}" --label io.x-k8s.kind.role=worker \
      "$KIND_NODE_IMAGE" >/dev/null
    wait_for 90 "containerd in ${NODE}" docker exec "$NODE" crictl info
    tok="$(docker exec "$CP" kubeadm token create --ttl 15m)"
    log "joining ${NODE} to the cluster"
    if ! out="$(docker exec "$NODE" kubeadm join "${CP}:6443" --token "$tok" --discovery-token-unsafe-skip-ca-verification \
          --node-name "$NODE" --ignore-preflight-errors=all 2>&1)"; then
      printf '%s\n' "$out" | sed "s/${tok}/<token>/g" | tail -n 8 >&2
      die 1 "kubeadm join failed for ${NODE}"
    fi
    wait_for 120 "node ${NODE} to be Ready" bash -c "[[ \"\$(kubectl get node ${NODE} -o jsonpath='{.status.conditions[?(@.type==\"Ready\")].status}')\" == True ]]"
    docker exec "$NODE" crictl pull "$AGENT_IMAGE" >/dev/null 2>&1 || true
    echo "node ${NODE} is Ready" ;;
  remove)
    need_docker; need_kubectl
    if kubectl get node "$NODE" >/dev/null 2>&1; then
      log "deleting node ${NODE}"
      kubectl delete node "$NODE" --wait=true --timeout=2m >&2 || true
    fi
    if [[ "$(docker inspect -f '{{index .Config.Labels "io.x-k8s.kind.cluster"}}' "$NODE" 2>/dev/null || true)" == "$LAB_CLUSTER" ]]; then
      log "removing the container ${NODE}"
      docker rm -f "$NODE" >/dev/null
    fi
    echo "node ${NODE} is gone" ;;
  *) die 2 "usage: add-node.sh add | remove" ;;
esac
