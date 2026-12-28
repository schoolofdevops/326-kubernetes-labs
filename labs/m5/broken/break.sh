#!/usr/bin/env bash
# Applies exactly one fault: stops the kubelet service on ONE worker node (k8s-lab-worker3). Prints nothing.
# Usage: break.sh
# Exit codes: 0 applied, 1 could not apply, 2 the cluster or the node is missing, or the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_docker; need_kubectl; require_context "$LAB_CLUSTER"
node="${LAB_CLUSTER}-worker3"
docker inspect "$node" >/dev/null 2>&1 || die 2 "the node container $node does not exist; run labs/m5/setup.sh"
# Only a worker is ever stopped: the control plane node must keep its kubelet.
docker exec "$node" systemctl stop kubelet || die 1 "could not stop the kubelet on $node"
