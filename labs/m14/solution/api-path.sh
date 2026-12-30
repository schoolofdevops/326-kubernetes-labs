#!/usr/bin/env bash
# Prints the API path of one object of the application, found by asking the cluster (discovery), not by remembering it.
# Usage: api-path.sh RESOURCE[.GROUP] NAME      for example: api-path.sh deployments.apps vote      or: api-path.sh pods worker
# Run it from the root of your clone. The namespace is instavote.
set -euo pipefail
ns=instavote
res="${1%%.*}"                       # deployments.apps -> deployments
group=""; [[ "$1" == *.* ]] && group="${1#*.}"   # deployments.apps -> apps (empty for the core group)
name="$2"

if [[ -z "$group" ]]; then
  base="/api/v1"                     # the core group has no name: /api/<version>
else
  # Step 1: ask the cluster which version of the group it prefers.
  # Read GET /apis with `kubectl get --raw /apis`, pick the group whose .name equals $group
  # and print its .preferredVersion.groupVersion (for apps that is apps/v1). Keep it in gv.
  gv="$(kubectl get --raw /apis | jq -r --arg g "$group" '.groups[] | select(.name == $g) | .preferredVersion.groupVersion')"
  base="/apis/$gv"                   # a named group: /apis/<group>/<version>
fi

# Step 2: ask the same document whether the resource is namespaced.
# Read $base with `kubectl get --raw "$base"` and take .namespaced of the entry in .resources whose .name equals $res.
namespaced="$(kubectl get --raw "$base" | jq -r --arg r "$res" '.resources[] | select(.name == $r) | .namespaced')"

if [[ "$namespaced" == "true" ]]; then
  echo "$base/namespaces/$ns/$res/$name"
else
  echo "$base/$res/$name"
fi
