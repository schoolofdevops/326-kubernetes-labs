#!/usr/bin/env bash
# Applies exactly one fault to the running web front end. Prints nothing.
# Usage: break.sh
# Exit codes: 0 applied, 1 could not apply, 2 the Deployment or the cluster is missing, or the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl; require_context "$LAB_CLUSTER"
kubectl get deployment vote >/dev/null 2>&1 || die 2 "the Deployment vote does not exist; finish the core path first"
# A teammate's one-line change: a tag that was never pushed. The manifest file on your disk is not touched.
kubectl set image deployment/vote vote=localhost:5001/instavote/vote:v4 >/dev/null
