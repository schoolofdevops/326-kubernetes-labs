#!/usr/bin/env bash
# Helper of checks.json, optional.checks.json and broken/checks.json: the checks that need more than one command or a wait.
# Every case that creates something creates it under its own name (check-*) and removes it again, so no case depends on the order
# of the walk. A case that waits (a mounted ConfigMap changes after a delay) waits with a bounded loop.
# Usage: check.sh chain | immutable | prefix | subpath | missing-key | no-demo-left
# Prints one word on success (stored, refused, prefixed, frozen, waiting, clean) and a short reason otherwise.
# Exit codes: 0 ran (read the output), 2 wrong call.
set -uo pipefail
K="kubectl --context kind-k8s-lab"
N="-n instavote"
IMG="busybox:1.37.0"
labels() { echo "labels: {app.kubernetes.io/name: $1, app.kubernetes.io/part-of: instavote, app.kubernetes.io/component: frontend, app.kubernetes.io/version: \"1\"}"; }
case "${1:-}" in
  chain)    # a vote sent to the Service vote reaches the table votes (settings of all three workloads work together)
    id="check-$RANDOM$RANDOM"
    $K exec worker -c worker $N -- wget -qO- -T 10 --header 'Content-Type: application/json' --header "X-Voter-ID: $id" \
      --post-data '{"choice":"cats"}' http://vote/vote >/dev/null 2>&1 || { echo "the vote was not accepted"; exit 0; }
    for _ in $(seq 1 30); do
      n="$($K exec deploy/db $N -- psql -U instavote -d votes -tA -c "select count(*) from votes where voter_id='$id'" 2>/dev/null)"
      [[ "$n" == 1 ]] && { echo stored; exit 0; }
      sleep 1
    done
    echo "the vote did not reach the table" ;;
  immutable)   # an immutable ConfigMap refuses a change to its data, and refuses to be made mutable again
    cat <<Y | $K apply $N -f - >/dev/null
apiVersion: v1
kind: ConfigMap
metadata: {name: check-frozen, $(labels check-frozen)}
immutable: true
data: {LOG_LEVEL: INFO}
Y
    a="$($K patch configmap check-frozen $N -p '{"data":{"LOG_LEVEL":"DEBUG"}}' 2>&1)"
    b="$($K patch configmap check-frozen $N -p '{"immutable":false}' 2>&1)"
    $K delete configmap check-frozen $N --ignore-not-found >/dev/null
    [[ "$a" == *"field is immutable"* && "$b" == *"field is immutable"* ]] && echo refused || echo "not refused: $a / $b" ;;
  prefix)   # envFrom with a prefix: every key becomes a variable, including keys with a dash or a dot
    cat <<Y | $K apply $N -f - >/dev/null
apiVersion: v1
kind: ConfigMap
metadata: {name: check-mixed, $(labels check-prefix)}
data: {LOG_LEVEL: INFO, max-conns: "10", app.mode: fast}
---
apiVersion: v1
kind: Pod
metadata: {name: check-prefix, $(labels check-prefix)}
spec:
  terminationGracePeriodSeconds: 1
  containers: [{name: c, image: $IMG, command: [sleep, "3600"], envFrom: [{prefix: APP_, configMapRef: {name: check-mixed}}]}]
Y
    $K wait --for=condition=Ready pod/check-prefix $N --timeout=90s >/dev/null 2>&1
    out="$($K exec check-prefix $N -- printenv 2>&1)"
    $K delete pod/check-prefix configmap/check-mixed $N --ignore-not-found --wait=false >/dev/null
    [[ "$out" == *"APP_LOG_LEVEL=INFO"* && "$out" == *"APP_max-conns=10"* && "$out" == *"APP_app.mode=fast"* ]] && echo prefixed || echo "missing variables" ;;
  subpath)   # a mounted ConfigMap changes inside the pod after a delay; a subPath mount of the same ConfigMap does not
    cat <<Y | $K apply $N -f - >/dev/null
apiVersion: v1
kind: ConfigMap
metadata: {name: check-motd, $(labels check-subpath)}
data: {greeting: hello}
---
apiVersion: v1
kind: Pod
metadata: {name: check-subpath, $(labels check-subpath)}
spec:
  terminationGracePeriodSeconds: 1
  containers:
    - name: c
      image: $IMG
      command: [sleep, "3600"]
      volumeMounts:
        - {name: m, mountPath: /etc/motd}
        - {name: m, mountPath: /etc/one/greeting, subPath: greeting}
  volumes: [{name: m, configMap: {name: check-motd}}]
Y
    $K wait --for=condition=Ready pod/check-subpath $N --timeout=90s >/dev/null 2>&1
    $K patch configmap check-motd $N -p '{"data":{"greeting":"goodbye"}}' >/dev/null
    seen=no
    for _ in $(seq 1 120); do
      [[ "$($K exec check-subpath $N -- cat /etc/motd/greeting 2>/dev/null)" == goodbye ]] && { seen=yes; break; }
      sleep 2
    done
    one="$($K exec check-subpath $N -- cat /etc/one/greeting 2>/dev/null)"
    $K delete pod/check-subpath configmap/check-motd $N --ignore-not-found --wait=false >/dev/null
    [[ "$seen" == yes && "$one" == hello ]] && echo frozen || echo "folder changed: $seen; subPath file: $one" ;;
  missing-key)   # a key that is not in the ConfigMap keeps the container from being created
    cat <<Y | $K apply $N -f - >/dev/null
apiVersion: v1
kind: Pod
metadata: {name: check-badkey, $(labels check-badkey)}
spec:
  terminationGracePeriodSeconds: 1
  containers: [{name: c, image: $IMG, command: [sleep, "3600"], env: [{name: LOG_LEVEL, valueFrom: {configMapKeyRef: {name: vote-config, key: NO_SUCH_KEY}}}]}]
Y
    r=""
    for _ in $(seq 1 30); do
      r="$($K get pod check-badkey $N -o jsonpath='{.status.containerStatuses[0].state.waiting.reason}' 2>/dev/null)"
      [[ "$r" == CreateContainerConfigError ]] && break
      sleep 2
    done
    $K delete pod/check-badkey $N --ignore-not-found --wait=false >/dev/null
    [[ "$r" == CreateContainerConfigError ]] && echo waiting || echo "reason: ${r:-none}" ;;
  no-demo-left)   # the optional sections leave none of their demo objects behind
    # a deleted pod stays visible for a moment while it stops: look for up to 30 seconds
    for _ in $(seq 1 15); do
      n="$($K get configmap,pod,deployment $N -o name 2>/dev/null | grep -E '/(check-|sample$|vote-config-v|config-demo|mixed-keys|motd|prefix-demo|subpath-demo)' | wc -l | tr -d ' ')"
      [[ "$n" == 0 ]] && { echo clean; exit 0; }
      sleep 2
    done
    echo "$n demo objects left" ;;
  *) echo "usage: check.sh chain | immutable | prefix | subpath | missing-key | no-demo-left" >&2; exit 2 ;;
esac
