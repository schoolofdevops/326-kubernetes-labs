#!/usr/bin/env bash
# Helper of checks.json and optional.checks.json: the checks that need more than one command. Each case creates what it needs from
# the files of this module (or reads what the walk left), and removes what it created, so it does not depend on the order of the walk.
# Usage: check.sh attempts | rerun | refuse | quorum | limits
# Prints "ok" on success and a short reason otherwise.
# Exit codes: 0 ran (read the output), 2 wrong call.
set -uo pipefail
K="kubectl --context kind-k8s-lab"
N="-n instavote"
SOL=labs/m19/solution/job-tally.yaml
sql() { $K exec $N deploy/db -- psql -U instavote -d votes -tAc "$1" </dev/null; }
case "${1:-}" in
  attempts) # a failure with exit code 75 was retried and not counted; a failure with exit code 42 was not retried
    uid="$($K get job tally $N -o jsonpath='{.metadata.uid}')"
    [[ -n "$uid" ]] || { echo "the Job tally does not exist"; exit 0; }
    a3="$(sql "select count(*) from batch_attempts where run_id = '$uid' and partition = 3")"
    a5="$(sql "select count(*) from batch_attempts where run_id = '$uid' and partition = 5")"
    failed="$($K get job tally $N -o jsonpath='{.status.failed}')"
    [[ "$a3" == 1 && "$a5" == 2 && "$failed" == 1 ]] && echo ok || echo "attempts-of-3=$a3 attempts-of-5=$a5 failed-pods-counted=$failed" ;;
  rerun) # the whole Job can run again and the results do not change
    before="$(sql "select md5(string_agg(partition || pod || finished_at::text, ',' order by partition)) from batch_results")"
    $K delete job tally $N --ignore-not-found --wait=true >/dev/null 2>&1
    $K apply -f "$SOL" >/dev/null || { echo "the solution file was refused"; exit 0; }
    $K wait --for=condition=failed job/tally $N --timeout=150s >/dev/null 2>&1 || { echo "the Job did not finish"; exit 0; }
    after="$(sql "select md5(string_agg(partition || pod || finished_at::text, ',' order by partition)) from batch_results")"
    rows="$(sql "select count(*) from batch_results")"
    [[ -n "$before" && "$before" == "$after" && "$rows" == 7 ]] && echo ok || echo "rows=$rows results-changed=$([[ "$before" == "$after" ]] && echo no || echo yes)" ;;
  refuse) # a pod failure policy needs restartPolicy Never: the API server refuses OnFailure
    out="$(sed 's/restartPolicy: Never/restartPolicy: OnFailure/; s/name: tally$/name: tally-refuse/' "$SOL" | $K apply --dry-run=server -f - 2>&1)"
    [[ "$out" == *'only "Never" is supported when podFailurePolicy is specified'* ]] && echo ok || echo "not refused: ${out:0:120}" ;;
  quorum) # a success policy ends the Job as successful once 6 indexes have succeeded, and stops the rest
    $K delete job tally-quorum $N --ignore-not-found --wait=true >/dev/null 2>&1
    $K apply -f labs/m19/optional/job-tally-quorum.yaml >/dev/null
    $K wait --for=condition=complete job/tally-quorum $N --timeout=120s >/dev/null 2>&1
    reason="$($K get job tally-quorum $N -o jsonpath='{.status.conditions[?(@.type=="Complete")].reason}')"
    done="$($K get job tally-quorum $N -o jsonpath='{.status.succeeded}')"
    sleep 3
    live="$($K get pods $N -l batch.kubernetes.io/job-name=tally-quorum --field-selector=status.phase!=Succeeded,status.phase!=Failed -o name | wc -l | tr -d ' ')"
    $K delete job tally-quorum $N --wait=true >/dev/null 2>&1
    [[ "$reason" == SuccessPolicy && "${done:-0}" -ge 6 && "$live" == 0 ]] && echo ok || echo "reason=$reason succeeded=$done pods-still-running=$live" ;;
  limits) # more failed indexes than maxFailedIndexes stop the Job
    $K delete job tally-limits $N --ignore-not-found --wait=true >/dev/null 2>&1
    $K apply -f labs/m19/optional/job-tally-limits.yaml >/dev/null
    $K wait --for=condition=failed job/tally-limits $N --timeout=150s >/dev/null 2>&1
    reason="$($K get job tally-limits $N -o jsonpath='{.status.conditions[?(@.type=="Failed")].reason}')"
    failed="$($K get job tally-limits $N -o jsonpath='{.status.failedIndexes}')"
    $K delete job tally-limits $N --wait=true >/dev/null 2>&1
    [[ "$reason" == MaxFailedIndexesExceeded && "$failed" == *,* ]] && echo ok || echo "reason=$reason failed-indexes=$failed" ;;
  *) echo "usage: check.sh attempts | rerun | refuse | quorum | limits" >&2; exit 2 ;;
esac
