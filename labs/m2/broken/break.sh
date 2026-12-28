#!/usr/bin/env bash
# Applies exactly one fault to the registry. Prints nothing.
# Usage: break.sh
# Exit codes: 0 applied, 1 could not apply, 2 the registry or the images it needs are missing.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_docker
repo="localhost:${REGISTRY_PORT}/instavote/vote"
curl -fs --max-time 3 "http://127.0.0.1:${REGISTRY_PORT}/v2/" >/dev/null 2>&1 || die 2 "the registry is not running"
for t in v1 v2; do
  curl -fs --max-time 3 "http://127.0.0.1:${REGISTRY_PORT}/v2/instavote/vote/manifests/$t" -o /dev/null \
    -H 'Accept: application/vnd.oci.image.index.v1+json' >/dev/null 2>&1 || die 2 "tag $t is not in the registry yet; finish the core path first"
done
# Copy the manifest of v2 over the tag v1, inside the registry. Nothing changes on this machine.
docker buildx imagetools create -t "$repo:v1" "$repo:v2" >/dev/null 2>&1 || exit 1
