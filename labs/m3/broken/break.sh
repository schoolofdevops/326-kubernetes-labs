#!/usr/bin/env bash
# Applies exactly one fault to your kubectl setup. Prints nothing.
# Usage: break.sh
# Exit codes: 0 applied, 1 could not apply, 2 the lab cluster is missing or the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_docker; need_kind; need_kubectl
kind_cluster_exists "$LAB_CLUSTER" || die 2 "the lab cluster ${LAB_CLUSTER} does not exist; finish the core path first"
# A second, one-node cluster; kind switches the current context to it, and that is the whole fault.
"$here/../../tools/cluster.sh" create single --cluster "${LAB_CLUSTER}-2" >/dev/null 2>&1 || exit 1
[[ "$(kubectl config current-context)" == "kind-${LAB_CLUSTER}-2" ]] || kubectl config use-context "kind-${LAB_CLUSTER}-2" >/dev/null
