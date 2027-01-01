#!/usr/bin/env bash
# Helper of checks.json, optional.checks.json and broken/checks.json: the checks that need more than one command. It NEVER prints a Secret value
# or a password: the Secret of the database login is read for its key names and its owner only. Output is captured into a variable first and then
# searched (S150).
# Usage: check.sh operator | types | cluster | owned | secret-keys | answers | app-untouched | optional-clean
# Prints one word on success and a short reason otherwise. Exit codes: 0 ran (read the output), 2 wrong call.
set -uo pipefail
K="kubectl --context kind-k8s-lab"
N="-n instavote"
primary() { $K get pods $N -l cnpg.io/cluster=votes-db,cnpg.io/instanceRole=primary -o jsonpath='{.items[0].metadata.name}' 2>/dev/null; }
case "${1:-}" in
  operator)   # the operator's release is deployed and its Deployment has its pod ready
    st="$(helm list -n cnpg-system -o json 2>/dev/null | jq -r '.[] | select(.name == "cnpg") | .status')"
    r="$($K get deployment cnpg-cloudnative-pg -n cnpg-system -o jsonpath='{.status.readyReplicas}' 2>/dev/null)"
    [ "$st" = deployed ] && [ "$r" = 1 ] && echo deployed || echo "release: '${st:-missing}', ready pods: '${r:-0}'" ;;
  types)   # the eleven types of the group are installed and the type Cluster is established
    n="$($K get crd -o name 2>/dev/null | grep -c '\.postgresql\.cnpg\.io$')"
    est="$($K get crd clusters.postgresql.cnpg.io -o jsonpath='{.status.conditions[?(@.type=="Established")].status}' 2>/dev/null)"
    [ "$n" = 11 ] && [ "$est" = True ] && echo installed || echo "types: '$n', Cluster established: '${est:-missing}'" ;;
  cluster)   # the custom resource asks for two instances and reports both ready
    want="$($K get cluster votes-db $N -o jsonpath='{.spec.instances}' 2>/dev/null)"
    ready="$($K get cluster votes-db $N -o jsonpath='{.status.readyInstances}' 2>/dev/null)"
    cond="$($K get cluster votes-db $N -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}' 2>/dev/null)"
    [ "$want" = 2 ] && [ "$ready" = 2 ] && [ "$cond" = True ] && echo ready || echo "instances asked: '$want', ready: '$ready', Ready condition: '$cond'" ;;
  owned)   # the operator's pods, volume claims and Services name the Cluster as owner; one primary and one replica
    bad="$($K get pods,pvc,svc $N -l cnpg.io/cluster=votes-db -o json 2>/dev/null | jq -r '[.items[] | select((.metadata.ownerReferences // []) | map(select(.kind == "Cluster" and .name == "votes-db")) | length == 0)] | length')"
    roles="$($K get pods $N -l cnpg.io/cluster=votes-db -o json 2>/dev/null | jq -r '[.items[].metadata.labels["cnpg.io/instanceRole"]] | sort | join(" ")')"
    [ "$bad" = 0 ] && [ "$roles" = "primary replica" ] && echo owned || echo "objects without the owner: '$bad', roles: '$roles'" ;;
  secret-keys)   # the login Secret exists, is owned by the Cluster and holds the keys the lab names (key names only, never the values)
    keys="$($K get secret votes-db-app $N -o json 2>/dev/null | jq -r '.data | keys | join(" ")')"
    owner="$($K get secret votes-db-app $N -o jsonpath='{.metadata.ownerReferences[0].kind}' 2>/dev/null)"
    case " $keys " in *" dbname "*" password "*" username "*) [ "$owner" = Cluster ] && echo keys || echo "owner: '$owner'" ;; *) echo "keys: '$keys'" ;; esac ;;
  answers)   # the primary answers a query and the replica reports that it is following (recovery mode)
    p="$(primary)"
    out=""; rec=""
    for i in 1 2 3 4 5 6; do
      out="$($K exec $p $N -c postgres -- psql -d votes -tAc 'select 1' 2>&1)"
      r="$($K get pods $N -l cnpg.io/cluster=votes-db,cnpg.io/instanceRole=replica -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)"
      rec="$($K exec $r $N -c postgres -- psql -d votes -tAc 'select pg_is_in_recovery()' 2>&1)"
      [ "$out" = 1 ] && [ "$rec" = t ] && { echo answers; exit 0; }
      sleep 5
    done
    echo "primary '$p': $(echo "$out" | head -n 1 | cut -c1-60); replica in recovery: '$(echo "$rec" | head -n 1 | cut -c1-60)'" ;;
  app-untouched)   # the application's own five Deployments are ready and the operator owns none of them
    ready="$($K get deployments $N -o json 2>/dev/null | jq -r '[.items[] | select(.status.readyReplicas != null and .status.readyReplicas == .spec.replicas) | .metadata.name] | sort | join(" ")')"
    owned="$($K get deployments $N -o json 2>/dev/null | jq -r '[.items[] | select((.metadata.ownerReferences // []) | length > 0)] | length')"
    [ "$ready" = "db redis result vote worker" ] && [ "$owned" = 0 ] && echo untouched || echo "ready: '$ready', owned: '$owned'" ;;
  optional-clean)   # the optional sections leave no extra Cluster behind and the type Cluster still works
    left="$($K get cluster $N -o json 2>/dev/null | jq -r '[.items[].metadata.name] | sort | join(" ")')"
    [ "$left" = votes-db ] && echo clean || echo "custom resources of type Cluster: '$left'" ;;
  *) echo "usage: check.sh operator|types|cluster|owned|secret-keys|answers|app-untouched|optional-clean" >&2; exit 2 ;;
esac
