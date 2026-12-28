#!/usr/bin/env bash
# Run a checks file and print one line per check. Needs jq.
# Usage: verify.sh [core|optional|broken]   (default: core)
# Exit codes: 0 every check passed, 1 at least one failed, 2 wrong call or jq is missing.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../tools/lib.sh"

# A KUBERC left exported in your shell would change what kubectl prints; the checks run without it.
unset KUBERC
which="${1:-core}"
case "$which" in
  core) file="$here/checks.json" ;;
  optional) file="$here/optional.checks.json" ;;
  broken) file="$here/broken/checks.json" ;;
  --help|-h) echo "Usage: verify.sh [core|optional|broken]"; exit 0 ;;
  *) die 2 "unknown argument: $which (core, optional or broken)" ;;
esac
need_tool jq "needed to read the checks file"
need_docker; need_tool kubectl

pass=0; fail=0
count="$(jq '.checks | length' "$file")"
for ((i = 0; i < count; i++)); do
  id="$(jq -r ".checks[$i].id" "$file")"
  run="$(jq -r ".checks[$i].run" "$file")"
  hint="$(jq -r ".checks[$i].hint // empty" "$file")"
  set +e; out="$(bash -c "$run" 2>&1)"; code=$?; set -e
  ok=0
  if jq -e ".checks[$i].assert | has(\"exit\")" "$file" >/dev/null; then
    [[ "$code" == "$(jq -r ".checks[$i].assert.exit" "$file")" ]] && ok=1
  elif jq -e ".checks[$i].assert | has(\"contains\")" "$file" >/dev/null; then
    [[ "$out" == *"$(jq -r ".checks[$i].assert.contains" "$file")"* ]] && ok=1
  elif jq -e ".checks[$i].assert | has(\"absent\")" "$file" >/dev/null; then
    [[ "$out" != *"$(jq -r ".checks[$i].assert.absent" "$file")"* ]] && ok=1
  elif jq -e ".checks[$i].assert | has(\"matches\")" "$file" >/dev/null; then
    grep -Eq "$(jq -r ".checks[$i].assert.matches" "$file")" <<<"$out" && ok=1
  fi
  if (( ok )); then pass=$((pass + 1)); echo "pass  $id"
  else fail=$((fail + 1)); echo "FAIL  $id${hint:+  ($hint)}"; fi
done
echo "$pass/$count checks passed"
(( fail == 0 ))
