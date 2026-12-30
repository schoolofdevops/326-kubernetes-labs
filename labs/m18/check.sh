#!/usr/bin/env bash
# Helper of checks.json and optional.checks.json: the checks that need more than one command. Each case creates what it needs from
# the files of this module, watches it, and removes it again, so it does not depend on what the walk left behind.
# Usage: check.sh rerun | suspend | deadline | restart
# Prints "ok" on success and a short reason otherwise.
# Exit codes: 0 ran (read the output), 2 wrong call.
set -uo pipefail
K="kubectl --context kind-k8s-lab"
N="-n instavote"
SOL=labs/m18/solution/job-db-schema.yaml
rows() { $K exec $N deploy/db -- psql -U instavote -d votes -tAc "select count(*) from schema_version"; }
case "${1:-}" in
  rerun)   # the schema step can run again on a database that has it, and the Job removes itself after the TTL
    $K delete job db-schema $N --ignore-not-found --wait=true >/dev/null 2>&1
    $K apply -f "$SOL" >/dev/null || { echo "the solution file was refused"; exit 0; }
    $K wait --for=condition=complete job/db-schema $N --timeout=90s >/dev/null 2>&1 || { echo "the Job did not complete"; exit 0; }
    kept=yes; $K get job db-schema $N >/dev/null 2>&1 || kept=no
    gone=no; for _ in $(seq 1 100); do $K get job db-schema $N >/dev/null 2>&1 || { gone=yes; break; }; sleep 2; done
    pods="$($K get pods $N -l batch.kubernetes.io/job-name=db-schema -o name | wc -l | tr -d ' ')"
    [[ "$kept" == yes && "$gone" == yes && "$pods" == 0 && "$(rows)" == 1 ]] && echo ok || echo "job-after-finish=$kept removed-by-ttl=$gone pods-left=$pods rows=$(rows)" ;;
  suspend) # a Job created suspended runs no pod; resuming it runs the pod to the end
    $K delete job suspend-probe $N --ignore-not-found --wait=true >/dev/null 2>&1
    $K apply -f - >/dev/null <<Y
apiVersion: batch/v1
kind: Job
metadata: {name: suspend-probe, namespace: instavote}
spec:
  suspend: true
  template:
    spec:
      restartPolicy: Never
      terminationGracePeriodSeconds: 1
      containers: [{name: c, image: "busybox:1.37.0", command: [sh, -c, "sleep 3"]}]
Y
    sleep 6
    held="$($K get pods $N -l batch.kubernetes.io/job-name=suspend-probe -o name | wc -l | tr -d ' ')"
    cond="$($K get job suspend-probe $N -o jsonpath='{.status.conditions[?(@.type=="Suspended")].status}')"
    $K patch job suspend-probe $N -p '{"spec":{"suspend":false}}' >/dev/null
    done=no; $K wait --for=condition=complete job/suspend-probe $N --timeout=90s >/dev/null 2>&1 && done=yes
    $K delete job suspend-probe $N --wait=true >/dev/null 2>&1
    [[ "$held" == 0 && "$cond" == True && "$done" == yes ]] && echo ok || echo "pods-while-suspended=$held suspended-condition=$cond completed-after-resume=$done" ;;
  deadline) # a task that runs past activeDeadlineSeconds is stopped and the Job fails with the reason DeadlineExceeded
    $K delete job too-slow $N --ignore-not-found --wait=true >/dev/null 2>&1
    $K apply -f labs/m18/optional/job-too-slow.yaml >/dev/null
    $K wait --for=condition=failed job/too-slow $N --timeout=90s >/dev/null 2>&1
    reason="$($K get job too-slow $N -o jsonpath='{.status.conditions[?(@.type=="Failed")].reason}')"
    pods="$($K get pods $N -l batch.kubernetes.io/job-name=too-slow -o name | wc -l | tr -d ' ')"
    $K delete job too-slow $N --wait=true >/dev/null 2>&1
    [[ "$reason" == DeadlineExceeded && "$pods" == 0 ]] && echo ok || echo "reason=$reason pods-left=$pods" ;;
  restart) # restartPolicy Never makes a new pod for each attempt; OnFailure restarts the container in the same pod
    $K delete job fail-never fail-onfailure $N --ignore-not-found --wait=true >/dev/null 2>&1
    $K apply -f labs/m18/optional/job-fail-never.yaml -f labs/m18/optional/job-fail-onfailure.yaml >/dev/null
    sleep 14
    never="$($K get pods $N -l batch.kubernetes.io/job-name=fail-never -o name | wc -l | tr -d ' ')"
    onf_pods="$($K get pods $N -l batch.kubernetes.io/job-name=fail-onfailure -o name | wc -l | tr -d ' ')"
    onf_restarts="$($K get pods $N -l batch.kubernetes.io/job-name=fail-onfailure -o jsonpath='{.items[0].status.containerStatuses[0].restartCount}')"
    $K wait --for=condition=failed job/fail-never job/fail-onfailure $N --timeout=150s >/dev/null 2>&1
    r1="$($K get job fail-never $N -o jsonpath='{.status.conditions[?(@.type=="Failed")].reason}')"
    r2="$($K get job fail-onfailure $N -o jsonpath='{.status.conditions[?(@.type=="Failed")].reason}')"
    $K delete job fail-never fail-onfailure $N --wait=true >/dev/null 2>&1
    [[ "$never" -ge 2 && "$onf_pods" == 1 && "${onf_restarts:-0}" -ge 1 && "$r1" == BackoffLimitExceeded && "$r2" == BackoffLimitExceeded ]] && echo ok || echo "never-pods=$never onfailure-pods=$onf_pods restarts=$onf_restarts reasons=$r1/$r2" ;;
  *) echo "usage: check.sh rerun | suspend | deadline | restart" >&2; exit 2 ;;
esac
