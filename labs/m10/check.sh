#!/usr/bin/env bash
# Helper of checks.json, optional.checks.json and broken/checks.json: the checks that need more than one command.
# Usage: check.sh start-order | vote-chain | worker-log | sidecar-stop-order | regular-stop-order | adapter-output
# Prints one word on success (ordered, stored, connected, after, together, plain) and something else otherwise.
# Exit codes: 0 ran (read the output), 2 wrong call.
set -uo pipefail
K="kubectl --context kind-k8s-lab"
N="-n instavote"
secs() { awk '{split($1,t,":"); print t[1]*3600+t[2]*60+t[3]}'; }
case "${1:-}" in
  start-order)   # the sidecar started first, the wait finished, then the worker container started
    p="$($K get pod worker $N -o json)"
    s="$(jq -r '.status.initContainerStatuses[]|select(.name=="log-shipper").state.running.startedAt' <<<"$p")"
    f="$(jq -r '.status.initContainerStatuses[]|select(.name=="wait-for-db").state.terminated.finishedAt' <<<"$p")"
    w="$(jq -r '.status.containerStatuses[]|select(.name=="worker").state.running.startedAt' <<<"$p")"
    [[ -n "$s" && -n "$f" && -n "$w" && ! "$s" > "$f" && ! "$f" > "$w" ]] && echo ordered || echo "not ordered: $s $f $w" ;;
  vote-chain)    # a vote pushed to the queue reaches the table votes
    id="check-$RANDOM$RANDOM"
    $K exec deploy/redis $N -- redis-cli rpush votes "{\"voter_id\":\"$id\",\"choice\":\"dogs\"}" >/dev/null
    for _ in $(seq 1 20); do
      n="$($K exec deploy/db $N -- psql -U instavote -d votes -tA -c "select count(*) from votes where voter_id='$id'")"
      [[ "$n" == 1 ]] && { echo stored; exit 0; }
      sleep 1
    done
    echo missing ;;
  worker-log)    # the worker log, read through the sidecar, shows the database connection (retries for 20 seconds)
    for _ in $(seq 1 20); do
      out="$($K logs worker -c log-shipper $N 2>&1)"
      [[ "$out" == *'Connected to PostgreSQL'* ]] && { echo connected; exit 0; }
      sleep 1
    done
    echo "$out" | tail -n 3 ;;
  sidecar-stop-order)   # native sidecar: the main container exits before the sidecar gets the stop signal
    $K apply -f labs/m10/optional/pod-order-sidecar.yaml >/dev/null
    $K wait --for=condition=Ready pod/order-sidecar $N --timeout=2m >/dev/null
    $K delete pod order-sidecar $N --wait=false >/dev/null
    out="$($K logs -f order-sidecar $N --all-containers --prefix 2>&1)"
    m="$(grep -n 'main exits' <<<"$out" | cut -d: -f1)"; s="$(grep -n 'sidecar received' <<<"$out" | cut -d: -f1)"
    [[ -n "$m" && -n "$s" && "$m" -lt "$s" ]] && echo after || echo "$out" ;;
  regular-stop-order)   # two regular containers: both get the stop signal in the same second (one second apart at most)
    $K apply -f labs/m10/optional/pod-order-regular.yaml >/dev/null
    $K wait --for=condition=Ready pod/order-regular $N --timeout=2m >/dev/null
    $K delete pod order-regular $N --wait=false >/dev/null
    out="$($K logs -f order-regular $N --all-containers --prefix 2>&1)"
    a="$(grep 'main received' <<<"$out" | awk '{print $2}' | secs)"; b="$(grep 'sidecar received' <<<"$out" | awk '{print $2}' | secs)"
    [[ -n "$a" && -n "$b" ]] && (( a - b <= 1 && b - a <= 1 )) && echo together || echo "$out" ;;
  adapter-output)       # the adapter prints plain text, not JSON
    $K apply -f labs/m10/optional/pod-adapter-demo.yaml >/dev/null
    $K wait --for=condition=Ready pod/adapter-demo $N --timeout=2m >/dev/null
    sleep 6
    out="$($K logs adapter-demo -c log-adapter $N)"
    $K delete pod adapter-demo $N --wait=false >/dev/null
    [[ "$out" == *' info vote number '* && "$out" != *'{"level"'* ]] && echo plain || echo "$out" ;;
  *) echo "usage: check.sh start-order | vote-chain | worker-log | sidecar-stop-order | regular-stop-order | adapter-output" >&2; exit 2 ;;
esac
