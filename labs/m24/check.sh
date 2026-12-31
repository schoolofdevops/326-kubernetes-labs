#!/usr/bin/env bash
# Helper of checks.json, optional.checks.json and broken/checks.json: the checks that need more than one command or a wait.
# Every case that creates something creates it under its own name (check-*) and removes it again, so no case depends on the order of the
# walk. A case that waits waits with a bounded loop. A case NEVER prints a Secret value or a token: it compares inside the script and
# prints one word. The checks of this module read only ConfigMap values (public placeholders) and never a Secret.
# Usage: check.sh fleet [KEY] | checksum-rolls | chain | signal-reloads | kubelet | no-reloader-left | no-demo-left
# Prints one word on success and a short reason otherwise. Exit codes: 0 ran (read the output), 2 wrong call.
set -uo pipefail
K="kubectl --context kind-k8s-lab"
N="-n instavote"
IMG="busybox:1.37.0"
labels() { echo "labels: {app.kubernetes.io/name: $1, app.kubernetes.io/part-of: instavote}"; }
pods() { $K get pods $N -l app.kubernetes.io/name=vote -o json | jq -r '.items[] | select(.metadata.deletionTimestamp == null and .status.phase == "Running") | .metadata.name'; }
case "${1:-}" in
  fleet)   # every running vote pod reads the value the ConfigMap holds, as a variable and as a file (default key LOG_LEVEL)
    key="${2:-LOG_LEVEL}"
    for _ in $(seq 1 20); do
      want="$($K get configmap vote-config $N -o jsonpath="{.data.$key}")"
      bad=""; count=0
      for p in $(pods); do
        count=$((count + 1))
        got="$($K exec "$p" $N -- sh -c "echo \"\$$key|\$(cat /etc/vote/$key)\"" 2>/dev/null)"
        [[ "$got" == "$want|$want" ]] && continue
        bad="$bad $p reads $got;"
      done
      [[ -z "$bad" && "$count" -ge 1 ]] && { echo fleet; exit 0; }
      sleep 3
    done
    echo "the ConfigMap says $want; $bad" ;;
  checksum-rolls)   # a changed annotation on the pod template starts a rollout on a throwaway Deployment
    $K delete deployment/check-roll $N --ignore-not-found --wait=true --timeout=60s >/dev/null 2>&1
    mk() { cat <<Y | $K apply $N -f - >/dev/null 2>&1
apiVersion: apps/v1
kind: Deployment
metadata: {name: check-roll, $(labels check-roll)}
spec:
  replicas: 1
  selector: {matchLabels: {app.kubernetes.io/name: check-roll}}
  template:
    metadata:
      labels: {app.kubernetes.io/name: check-roll, app.kubernetes.io/part-of: instavote}
      annotations: {checksum/config: "$1"}
    spec:
      terminationGracePeriodSeconds: 1
      containers: [{name: c, image: $IMG, command: [sleep, "3600"]}]
Y
    }
    mk aaaa; $K rollout status deployment/check-roll $N --timeout=90s >/dev/null 2>&1
    first="$($K get rs $N -l app.kubernetes.io/name=check-roll -o name | wc -l | tr -d ' ')"
    mk bbbb; $K rollout status deployment/check-roll $N --timeout=90s >/dev/null 2>&1
    second="$($K get rs $N -l app.kubernetes.io/name=check-roll -o name | wc -l | tr -d ' ')"
    seen="$($K get pods $N -l app.kubernetes.io/name=check-roll -o json | jq -r '[.items[] | select(.metadata.deletionTimestamp == null) | .metadata.annotations["checksum/config"]] | join(",")')"
    $K delete deployment/check-roll $N --ignore-not-found --wait=true --timeout=60s >/dev/null 2>&1
    [[ "$first" == 1 && "$second" == 2 && "$seen" == bbbb ]] && echo checksum-rolls || echo "ReplicaSets before: $first, after: $second; running pod annotation: $seen" ;;
  chain)   # a vote sent to the Service vote reaches the table votes
    id="check-$RANDOM$RANDOM"
    $K exec worker -c worker $N -- wget -qO- -T 10 --header 'Content-Type: application/json' --header "X-Voter-ID: $id" \
      --post-data '{"choice":"cats"}' http://vote/vote >/dev/null 2>&1 || { echo "the vote was not accepted"; exit 0; }
    for _ in $(seq 1 30); do
      n="$($K exec deploy/db $N -- sh -c "psql -U \"\$POSTGRES_USER\" -d votes -tA -c \"select count(*) from votes where voter_id='$id'\"" 2>/dev/null)"
      [[ "$n" == 1 ]] && { echo stored; exit 0; }
      sleep 1
    done
    echo "the vote did not reach the table" ;;
  signal-reloads)   # a program that traps SIGHUP reads its file again on the signal, once the file has changed (waits up to four minutes)
    $K delete pod/check-hup configmap/check-hup $N --ignore-not-found --wait=true --timeout=60s >/dev/null 2>&1
    cat <<Y | $K apply $N -f - >/dev/null 2>&1
apiVersion: v1
kind: ConfigMap
metadata: {name: check-hup, $(labels check-hup)}
data: {M: before}
---
apiVersion: v1
kind: Pod
metadata: {name: check-hup, $(labels check-hup)}
spec:
  terminationGracePeriodSeconds: 1
  containers:
    - name: c
      image: $IMG
      command: [sh, -c, 'load() { echo "loaded:\$(cat /etc/w/M)"; }; load; trap load HUP; while true; do sleep 1; done']
      volumeMounts: [{name: w, mountPath: /etc/w}]
  volumes: [{name: w, configMap: {name: check-hup}}]
Y
    $K wait --for=condition=Ready pod/check-hup $N --timeout=90s >/dev/null 2>&1
    $K patch configmap check-hup $N -p '{"data":{"M":"after"}}' >/dev/null
    seen=no
    for _ in $(seq 1 120); do
      [[ "$($K exec check-hup $N -- cat /etc/w/M 2>/dev/null)" == after ]] && { seen=yes; break; }
      sleep 2
    done
    before="$($K logs check-hup $N 2>/dev/null | tail -n 1)"
    $K exec check-hup $N -- kill -HUP 1 >/dev/null 2>&1
    sleep 3
    after="$($K logs check-hup $N 2>/dev/null | tail -n 1)"
    $K delete pod/check-hup configmap/check-hup $N --ignore-not-found --wait=true --timeout=60s >/dev/null 2>&1
    [[ "$seen" == yes && "$before" == "loaded:before" && "$after" == "loaded:after" ]] && echo signal-reloads || echo "file changed: $seen; log before the signal: $before; after: $after" ;;
  kubelet)   # the kubelet settings that decide how soon a mounted file changes
    node="$($K get nodes -o name | grep worker | head -n 1)"
    out="$($K get --raw "/api/v1/nodes/${node#node/}/proxy/configz" 2>/dev/null | jq -r '.kubeletconfig | .syncFrequency + "|" + .configMapAndSecretChangeDetectionStrategy')"
    [[ "$out" == "1m0s|Watch" ]] && echo kubelet || echo "kubelet reports: $out" ;;
  no-reloader-left)   # the reloader of the optional section and everything it created is gone
    rel="$(helm status reloader -n reloader 2>&1 | head -n 1)"
    ns="$($K get namespace reloader -o name 2>&1 | head -n 1)"
    cr="$($K get clusterrole,clusterrolebinding -o name 2>/dev/null | grep -c reloader)"
    [[ "$rel" == *"not found"* && "$ns" == *NotFound* && "$cr" == 0 ]] && echo reloader-gone || echo "release: $rel; namespace: $ns; cluster roles: $cr" ;;
  no-demo-left)   # the lab and its optional sections leave none of their demo objects behind
    for _ in $(seq 1 45); do   # up to 90 seconds: a throwaway object of another check can take a while to go on a busy node
      n="$($K get pod,configmap,deployment $N -o name 2>/dev/null | grep -E '/(check-|watch-poll$|watch-signal$|watcher-config$|watcher-script$|vote-config-v2$|vote-auto$)' | wc -l | tr -d ' ')"
      [[ "$n" == 0 ]] && { echo clean; exit 0; }
      sleep 2
    done
    echo "$n demo objects left" ;;
  *) echo "usage: check.sh fleet [KEY] | checksum-rolls | chain | signal-reloads | kubelet | no-reloader-left | no-demo-left" >&2; exit 2 ;;
esac
