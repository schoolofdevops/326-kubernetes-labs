#!/usr/bin/env bash
# Writes labs/m14/work-path.txt: the API path of the web front end Deployment, written the way an old manifest or an old script wrote it.
# Usage: break.sh
# Exit codes: 0 written, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl
require_context "$LAB_CLUSTER"
echo "/apis/apps/v1beta1/namespaces/instavote/deployments/vote" > "$here/../work-path.txt"
