#!/usr/bin/env bash
# Puts the faulty script labs/m6/show-images.sh in place: its JSONPath expression has a wrong field path.
# The cluster is not touched. Usage: break.sh
# Exit codes: 0 applied, 1 could not apply, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl
cp "$here/show-images.sh" "$here/../show-images.sh"
chmod +x "$here/../show-images.sh"
