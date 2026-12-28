#!/usr/bin/env bash
# Puts the faulty manifest labs/m7/worker-broken.yaml in place: one field name is misspelled.
# The cluster is not touched. Usage: break.sh
# Exit codes: 0 applied, 1 could not apply, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl
cp "$here/worker-broken.yaml" "$here/../worker-broken.yaml"
