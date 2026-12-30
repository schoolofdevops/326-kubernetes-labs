#!/usr/bin/env bash
# Helper of checks.json and optional.checks.json: the checks that need more than one command or a schedule tick. Each case that
# creates something creates it under its own name (check-*) and removes it, so it does not depend on the order of the walk, and
# it does not depend on the minute it starts in: it waits for each tick with a bounded timeout.
# Usage: check.sh rows | refuse | forbid | zones | deadline
# Prints "ok" on success and a short reason otherwise.
# Exit codes: 0 ran (read the output), 2 wrong call.
set -uo pipefail
K="kubectl --context kind-k8s-lab"
N="-n instavote"
SOL=labs/m20/solution/cronjob-cleanup.yaml
sql() { $K exec $N deploy/db -- psql -U instavote -d votes -tAc "$1" </dev/null; }
# demo <name> <schedule> <timezone> <extra spec lines> <command>: apply a small CronJob of this check
demo() {
  cat <<Y | $K apply $N -f - >/dev/null
apiVersion: batch/v1
kind: CronJob
metadata:
  name: $1
  namespace: instavote
  labels: {app.kubernetes.io/name: $1, app.kubernetes.io/part-of: instavote, app.kubernetes.io/component: database, app.kubernetes.io/version: "1"}
spec:
  schedule: "$2"
  timeZone: "$3"
$4
  jobTemplate:
    metadata:
      labels: {app.kubernetes.io/name: $1, app.kubernetes.io/part-of: instavote, app.kubernetes.io/component: database, app.kubernetes.io/version: "1"}
    spec:
      backoffLimit: 0
      template:
        metadata:
          labels: {app.kubernetes.io/name: $1, app.kubernetes.io/part-of: instavote, app.kubernetes.io/component: database, app.kubernetes.io/version: "1"}
        spec:
          restartPolicy: Never
          terminationGracePeriodSeconds: 1
          containers:
            - name: task
              image: postgres:17-alpine
              command: ["sh", "-c", "$5"]
Y
}
drop() { $K delete cronjob "$@" $N --ignore-not-found --wait=true >/dev/null 2>&1; $K delete jobs $N -l "app.kubernetes.io/name in ($(echo "$@" | tr ' ' ','))" --ignore-not-found >/dev/null 2>&1; }
# wait_for <seconds> <command...>: poll every 2 seconds until the command succeeds
wait_for() { local end=$((SECONDS + $1)); shift; until "$@" >/dev/null 2>&1; do (( SECONDS >= end )) && return 1; sleep 2; done; }
has_last() { [[ -n "$($K get cronjob "$1" $N -o jsonpath='{.status.lastScheduleTime}')" ]]; }
has_event() { [[ -n "$($K get events $N --field-selector "reason=$2,involvedObject.name=$1" -o name)" ]]; }
case "${1:-}" in
  rows) # the cleanup removed what is older than 7 days and kept what is newer
    r="$(sql "select count(*) filter (where created_at < now() - interval '7 days') || ' ' || count(*) from audit_log")"
    [[ "$r" == "0 5" ]] && echo ok || echo "older-than-7-days and total: '$r' (expected '0 5')" ;;
  refuse) # the API server refuses a policy that does not exist, a time zone inside the schedule and an unknown time zone
    a="$(sed 's/concurrencyPolicy: Forbid/concurrencyPolicy: Sometimes/' "$SOL" | $K apply --dry-run=server -f - 2>&1)"
    b="$(sed 's/schedule: "30 2 \* \* \*"/schedule: "CRON_TZ=UTC 30 2 * * *"/' "$SOL" | $K apply --dry-run=server -f - 2>&1)"
    c="$(sed 's#timeZone: "Etc/UTC"#timeZone: "Mars/Olympus"#' "$SOL" | $K apply --dry-run=server -f - 2>&1)"
    [[ "$a" == *'supported values: "Allow", "Forbid", "Replace"'* && "$b" == *'cannot use TZ or CRON_TZ in schedule'* && "$c" == *'unknown time zone Mars/Olympus'* ]] && echo ok || echo "not all refused: ${a:0:80} | ${b:0:80} | ${c:0:80}" ;;
  forbid) # with Forbid a second tick is refused while the first run still runs: one Job, event JobAlreadyActive
    drop check-forbid
    demo check-forbid "* * * * *" Etc/UTC "  concurrencyPolicy: Forbid" "sleep 200"
    wait_for 100 has_last check-forbid || { drop check-forbid; echo "no run was started within 100 seconds"; exit 0; }
    wait_for 100 has_event check-forbid JobAlreadyActive; ev=$?
    jobs="$($K get jobs $N -l app.kubernetes.io/name=check-forbid -o name | wc -l | tr -d ' ')"
    drop check-forbid
    [[ "$ev" == 0 && "$jobs" == 1 ]] && echo ok || echo "event-seen=$([[ $ev == 0 ]] && echo yes || echo no) jobs=$jobs" ;;
  zones) # the same schedule text in two zones: exactly one of the two is in its hours at any minute
    drop check-zone-utc check-zone-plus12
    sed 's/zone-utc/check-zone-utc/g; s/zone-plus12/check-zone-plus12/g' labs/m20/optional/cronjob-zones.yaml | $K apply -f - >/dev/null
    wait_for 100 bash -c "[[ -n \"\$($K get cronjob check-zone-utc check-zone-plus12 $N -o jsonpath='{.items[*].status.lastScheduleTime}')\" ]]"
    sleep 2
    n="$($K get cronjob check-zone-utc check-zone-plus12 $N -o jsonpath='{.items[*].status.lastScheduleTime}' | wc -w | tr -d ' ')"
    drop check-zone-utc check-zone-plus12
    [[ "$n" == 1 ]] && echo ok || echo "$n of the two CronJobs have run (expected exactly 1)" ;;
  deadline) # resumed 25 seconds after a tick, a CronJob with a deadline of 10 seconds starts no Job for the missed minute
    drop check-deadline
    demo check-deadline "* * * * *" Etc/UTC "  suspend: true
  startingDeadlineSeconds: 10" "true"
    s="$(date +%S)"; s=$((10#$s))
    sleep $((60 - s + 25))
    $K patch cronjob check-deadline $N -p '{"spec":{"suspend":false}}' >/dev/null
    sleep 5
    jobs="$($K get jobs $N -l app.kubernetes.io/name=check-deadline -o name | wc -l | tr -d ' ')"
    last="$($K get cronjob check-deadline $N -o jsonpath='{.status.lastScheduleTime}')"
    # and it runs again at the next tick
    wait_for 60 has_last check-deadline; later=$?
    drop check-deadline
    [[ "$jobs" == 0 && -z "$last" && "$later" == 0 ]] && echo ok || echo "jobs-right-after-resume=$jobs last=${last:-none} ran-at-next-tick=$([[ $later == 0 ]] && echo yes || echo no)" ;;
  *) echo "usage: check.sh rows | refuse | forbid | zones | deadline" >&2; exit 2 ;;
esac
