#!/usr/bin/env bash
# The fault of the break-and-fix section: sets the CPU request and limit of the web front end to 8 (eight CPUs, a value no node offers) and waits until the new pod is Pending.
# Nothing in the output names the fault. The old pods keep serving (maxUnavailable is 0), so the application still answers.
# Usage: break.sh
# Exit codes: 0 applied, 1 the new pod did not appear in time, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl
require_context "$LAB_CLUSTER"
kubectl patch deployment vote -n instavote --type=json -p '[{"op":"replace","path":"/spec/template/spec/containers/0/resources/requests/cpu","value":"8"},{"op":"replace","path":"/spec/template/spec/containers/0/resources/limits/cpu","value":"8"}]' >/dev/null
wait_for 120 "a pod of the web front end to wait for a node" bash -c '[[ -n "$(kubectl get pods -n instavote --field-selector=status.phase=Pending -o name)" ]]'
echo "change applied"
