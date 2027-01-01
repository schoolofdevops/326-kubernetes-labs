#!/usr/bin/env bash
# Helper of checks.json, optional.checks.json and broken/checks.json: the checks that need more than one command. It NEVER prints a Secret value or
# a password; the login stays inside the pod psql-client (PGUSER and PGPASSWORD come from the Secret db-credentials by secretKeyRef). Output is captured
# into a variable first and then searched (S150).
# Usage: check.sh release | database-ready | rows | image | app-database | rollback-recorded | optional-clean
# Prints one word on success and a short reason otherwise. Exit codes: 0 ran (read the output), 2 wrong call.
set -uo pipefail
K="kubectl --context kind-k8s-lab"
N="-n instavote"
rel_json() { helm list $N -o json 2>/dev/null; }
case "${1:-}" in
  release)   # the release pgdb is deployed and stands at revision 4 or later
    st="$(rel_json | jq -r '.[] | select(.name == "pgdb") | .status + " " + .revision')"
    set -- $st
    [ "${1:-}" = deployed ] && [ "${2:-0}" -ge 4 ] && echo deployed || echo "release: '${st:-missing}'" ;;
  database-ready)   # the StatefulSet has its pod ready and the Service has a ready endpoint
    r="$($K get statefulset pgdb-postgres $N -o jsonpath='{.status.readyReplicas}' 2>/dev/null)"
    ep="$($K get endpointslices $N -l kubernetes.io/service-name=pgdb-postgres -o json 2>/dev/null | jq -r '[.items[].endpoints[]? | select(.conditions.ready == true)] | length')"
    [ "$r" = 1 ] && [ "$ep" = 1 ] && echo ready || echo "ready pods: '$r', ready endpoints: '$ep'" ;;
  rows)   # the database answers through its Service, from the pod psql-client, and holds the two rows the page wrote
    out=""
    for i in 1 2 3 4 5 6; do
      out="$($K exec psql-client $N -- psql -tAc "select count(*) from releases where note in ('first install','after upgrade')" 2>&1)"
      [ "$out" = 2 ] && { echo rows; exit 0; }
      sleep 5
    done
    echo "answer: $(echo "$out" | head -n 1 | cut -c1-80)" ;;
  image)   # the pod runs the pinned image and the memory request of the upgrade
    img="$($K get pod pgdb-postgres-0 $N -o jsonpath='{.spec.containers[0].image}' 2>/dev/null)"
    mem="$($K get statefulset pgdb-postgres $N -o jsonpath='{.spec.template.spec.containers[0].resources.requests.memory}' 2>/dev/null)"
    [ "$img" = docker.io/postgres:17.10 ] && [ "$mem" = 256Mi ] && echo pinned || echo "image: '$img', memory request: '$mem'" ;;
  app-database)   # the application's own database is still the Deployment db, ready, and no release touched it
    r="$($K get deployment db $N -o jsonpath='{.status.readyReplicas}' 2>/dev/null)"
    owner="$($K get deployment db $N -o jsonpath='{.metadata.labels.app\.kubernetes\.io/managed-by}' 2>/dev/null)"
    [ "$r" = 1 ] && [ "$owner" != Helm ] && echo untouched || echo "db ready: '$r', managed-by: '$owner'" ;;
  rollback-recorded)   # the history holds a rollback and the values hold no password
    h="$(helm history pgdb $N 2>/dev/null)"
    v="$(helm get values pgdb $N 2>/dev/null)"
    case "$h" in *"Rollback to 2"*) ;; *) echo "no rollback in the history"; exit 0 ;; esac
    case "$v" in *password:\ *) echo "the values hold a password entry"; exit 0 ;; esac
    echo recorded ;;
  optional-clean)   # optional sections leave no second release, no second namespace and no misspelled key in the release values
    left="$(helm list -A -o json 2>/dev/null | jq -r '[.[] | select(.name != "pgdb") | .name] | join(" ")')"
    ns="$($K get namespace instavote-two -o name 2>/dev/null)"
    typo="$(helm get values pgdb $N -o json 2>/dev/null | jq -r 'paths(scalars) | join(".")' | grep -c 'requestedSze')"
    [ -z "$left" ] && [ -z "$ns" ] && [ "$typo" = 0 ] && echo clean || echo "other releases: '$left', namespace: '$ns', typo keys: '$typo'" ;;
  *) echo "usage: check.sh release|database-ready|rows|image|app-database|rollback-recorded|optional-clean" >&2; exit 2 ;;
esac
