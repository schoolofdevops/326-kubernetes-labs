#!/usr/bin/env bash
# Helper of checks.json, optional.checks.json and broken/checks.json: the checks that need more than one command or a wait.
# A case that needs a pod runs a throwaway pod (busybox) under its own name (check-*), reads its log and deletes it. The output is captured
# first and then searched: a pipe from "kubectl run -i" into grep -q ends the pipeline early and leaves the pod behind (S150). A case NEVER prints a Secret value.
# Usage: check.sh proof | services-by-name | no-bare-pods | login-from-secret | five-ready | database-name | seed-clean | probes-and-requests
# Prints one word on success and a short reason otherwise. Exit codes: 0 ran (read the output), 2 wrong call.
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
K="kubectl --context kind-k8s-lab"
N="-n instavote"
IMG="busybox:1.37.0"
VOTE_URL="http://127.0.0.1:8080"; RESULT_URL="http://127.0.0.1:8443"
# run_once <name> <shell command>: run the command in a throwaway pod in instavote and print its log.
run_once() {
  local n="$1" cmd="$2" ph="" _
  $K delete pod "$n" $N --ignore-not-found --now >/dev/null 2>&1
  $K run "$n" $N --restart=Never --image="$IMG" --command -- sh -c "$cmd" >/dev/null 2>&1
  for _ in $(seq 1 60); do
    ph="$($K get pod "$n" $N -o jsonpath='{.status.phase}' 2>/dev/null)"
    case "$ph" in Succeeded|Failed) break ;; esac
    sleep 2
  done
  $K logs "$n" $N 2>&1
  $K delete pod "$n" $N --ignore-not-found --now >/dev/null 2>&1
}
case "${1:-}" in
  proof)   # one vote through the web front end (laptop port 8080) is counted by the results page (laptop port 8443); only a refused request is retried (a fresh Service can refuse for a second, S138), a vote that is accepted and not counted fails at once
    for _ in 1 2 3 4 5 6; do
      out="$(bash -c ". '$here/../tools/lib.sh'; cast_and_count $VOTE_URL $RESULT_URL 20" 2>&1)"
      case "$out" in *"count=1") echo counted; exit 0 ;; esac
      case "$out" in *"vote-status="*) sleep 5 ;; *) break ;; esac
    done
    echo "not counted: $(echo "$out" | tail -n 1)" ;;
  services-by-name)   # the web front end and the results page answer on port 80 of their Service names, from a pod
    out=""
    for i in 1 2 3; do
      out="$(run_once "check-names-$i" 'wget -qO- -T 3 http://vote/version; echo; wget -qO- -T 3 http://result/version; echo')"
      case "$out" in *'"service":"vote"'*'"service":"result"'*) echo answered; exit 0 ;; esac
      sleep 3
    done
    echo "got: $(echo "$out" | head -n 2 | tr '\n' ' ')" ;;
  no-bare-pods)   # every pod of the namespace is owned by a controller: the Pod worker of modules 7 to 27 is gone
    bare="$($K get pods $N -o json | jq -r '[.items[] | select(.metadata.ownerReferences == null) | .metadata.name] | join(" ")')"
    [[ -z "$bare" ]] && echo owned || echo "pods with no owner: $bare" ;;
  login-from-secret)   # no Deployment of the application carries the database password as a plain value: every POSTGRES_PASSWORD comes from a Secret
    plain="$($K get deployments $N -o json | jq -r '[.items[] | .metadata.name as $d | .spec.template.spec.containers[].env // [] | .[] | select(.name == "POSTGRES_PASSWORD" and .value != null) | $d] | join(" ")')"
    refs="$($K get deployments $N -o json | jq -r '[.items[] | .spec.template.spec.containers[].env // [] | .[] | select(.name == "POSTGRES_PASSWORD" and .valueFrom.secretKeyRef.name == "db-credentials")] | length')"
    [[ -z "$plain" && "$refs" -ge 3 ]] && echo secret || echo "plain: '$plain', secretKeyRef count: $refs" ;;
  five-ready)   # the five Deployments have every replica ready
    got="$($K get deployments $N -o json | jq -r '[.items[] | select(.status.readyReplicas != null and .status.readyReplicas == .spec.replicas) | .metadata.name] | sort | join(" ")')"
    [[ "$got" == "db redis result vote worker" ]] && echo ready || echo "ready: $got" ;;
  database-name)   # the Service db exists with the port 5432 and one ready endpoint, and the Service database (the break) is gone
    ep="$($K get endpointslices $N -l kubernetes.io/service-name=db -o json | jq -r '[.items[].endpoints[]? | select(.conditions.ready == true)] | length')"
    $K get service database $N >/dev/null 2>&1 && { echo "the Service database still exists"; exit 0; }
    [[ "$ep" == 1 ]] && echo named || echo "ready endpoints behind the Service db: $ep" ;;
  seed-clean)   # no Job, CronJob or table rows of the optional section 2 are left
    left="$($K get jobs,cronjobs $N -o name 2>/dev/null | tr '\n' ' ')"
    rows="$($K exec deploy/db $N -- sh -c "psql -U \"\$POSTGRES_USER\" -d votes -tA -c \"select count(*) from votes where voter_id like 'seed-%'\"" 2>/dev/null)"
    [[ -z "${left// /}" && "$rows" == 0 ]] && echo clean || echo "left: '$left' seed rows: '$rows'" ;;
  probes-and-requests)   # every Deployment has a readiness probe and a cpu request on its first container
    got="$($K get deployments $N -o json | jq -r '[.items[] | select(.spec.template.spec.containers[0].readinessProbe != null and .spec.template.spec.containers[0].resources.requests.cpu != null) | .metadata.name] | sort | join(" ")')"
    [[ "$got" == "db redis result vote worker" ]] && echo set || echo "set on: $got" ;;
  *) echo "usage: check.sh proof|services-by-name|no-bare-pods|login-from-secret|five-ready|database-name|seed-clean|probes-and-requests" >&2; exit 2 ;;
esac
