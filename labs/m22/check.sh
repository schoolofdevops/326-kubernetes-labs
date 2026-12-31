#!/usr/bin/env bash
# Helper of checks.json, optional.checks.json and broken/checks.json: the checks that need more than one command or a wait.
# Every case that creates something creates it under its own name (check-*) and removes it again, so no case depends on the order
# of the walk. A case that waits (a mounted Secret changes after a delay) waits with a bounded loop.
# A case NEVER prints a Secret value: it compares inside the script and prints one word.
# Usage: check.sh chain | tls | modes | refresh | applycopy | no-demo-left
# Prints one word on success (stored, tls, modes, refreshed, copy, clean) and a short reason otherwise.
# Exit codes: 0 ran (read the output), 2 wrong call.
set -uo pipefail
K="kubectl --context kind-k8s-lab"
N="-n instavote"
IMG="busybox:1.37.0"
labels() { echo "labels: {app.kubernetes.io/name: $1, app.kubernetes.io/part-of: instavote}"; }
case "${1:-}" in
  chain)    # a vote sent to the Service vote reaches the table votes (the login from the Secret works for the database and the worker)
    id="check-$RANDOM$RANDOM"
    $K exec worker -c worker $N -- wget -qO- -T 10 --header 'Content-Type: application/json' --header "X-Voter-ID: $id" \
      --post-data '{"choice":"cats"}' http://vote/vote >/dev/null 2>&1 || { echo "the vote was not accepted"; exit 0; }
    for _ in $(seq 1 30); do
      n="$($K exec deploy/db $N -- sh -c "psql -U \"\$POSTGRES_USER\" -d votes -tA -c \"select count(*) from votes where voter_id='$id'\"" 2>/dev/null)"
      [[ "$n" == 1 ]] && { echo stored; exit 0; }
      sleep 1
    done
    echo "the vote did not reach the table" ;;
  tls)   # a TLS Secret has the type kubernetes.io/tls, two keys, and its certificate has the subject the lab made it with
    d="$(mktemp -d)"
    openssl req -x509 -newkey rsa:2048 -nodes -keyout "$d/tls.key" -out "$d/tls.crt" -days 2 -subj "/CN=check.lab.local" >/dev/null 2>&1 || { rm -rf "$d"; echo "openssl failed"; exit 0; }
    $K create secret tls check-tls $N --cert="$d/tls.crt" --key="$d/tls.key" >/dev/null 2>&1
    rm -rf "$d"
    t="$($K get secret check-tls $N -o jsonpath='{.type}' 2>/dev/null)"
    k="$($K get secret check-tls $N -o json 2>/dev/null | jq -r '.data | keys | join(",")')"
    s="$($K get secret check-tls $N -o jsonpath='{.data.tls\.crt}' 2>/dev/null | base64 -d | openssl x509 -noout -subject 2>/dev/null)"
    $K delete secret check-tls $N --ignore-not-found >/dev/null
    [[ "$t" == kubernetes.io/tls && "$k" == "tls.crt,tls.key" && "$s" == *check.lab.local* ]] && echo tls || echo "type: $t; keys: $k; subject seen: ${s:+yes}" ;;
  modes)   # a mounted Secret is a tmpfs, and defaultMode and a per-key mode set the permissions of the files
    $K delete pod/check-modes secret/check-modes $N --ignore-not-found --wait=true --timeout=60s >/dev/null 2>&1
    cat <<Y | $K apply $N -f - >/dev/null 2>&1
apiVersion: v1
kind: Secret
metadata: {name: check-modes, $(labels check-modes)}
stringData: {a: lab-only-a, b: lab-only-b}
---
apiVersion: v1
kind: Pod
metadata: {name: check-modes, $(labels check-modes)}
spec:
  terminationGracePeriodSeconds: 1
  containers:
    - name: c
      image: $IMG
      command: [sleep, "3600"]
      volumeMounts: [{name: s, mountPath: /etc/s, readOnly: true}]
  volumes: [{name: s, secret: {secretName: check-modes, defaultMode: 0400, items: [{key: a, path: a}, {key: b, path: b, mode: 0444}]}}]
Y
    $K wait --for=condition=Ready pod/check-modes $N --timeout=90s >/dev/null 2>&1
    m="$($K exec check-modes $N -- stat -L -c '%a' /etc/s/a /etc/s/b 2>&1 | tr '\n' ' ')"
    fs="$($K exec check-modes $N -- sh -c 'mount | grep " /etc/s " | cut -d" " -f1,5' 2>&1)"
    $K delete pod/check-modes secret/check-modes $N --ignore-not-found --wait=true --timeout=60s >/dev/null 2>&1
    [[ "$m" == "400 444 " && "$fs" == "tmpfs tmpfs" ]] && echo modes || echo "modes: $m; mount: $fs" ;;
  refresh)   # a mounted Secret changes inside the pod after a delay; a variable from the same Secret does not
    $K delete pod/check-refresh secret/check-refresh $N --ignore-not-found --wait=true --timeout=60s >/dev/null 2>&1
    cat <<Y | $K apply $N -f - >/dev/null 2>&1
apiVersion: v1
kind: Secret
metadata: {name: check-refresh, $(labels check-refresh)}
stringData: {k: lab-only-before}
---
apiVersion: v1
kind: Pod
metadata: {name: check-refresh, $(labels check-refresh)}
spec:
  terminationGracePeriodSeconds: 1
  containers:
    - name: c
      image: $IMG
      command: [sleep, "3600"]
      env: [{name: K, valueFrom: {secretKeyRef: {name: check-refresh, key: k}}}]
      volumeMounts: [{name: s, mountPath: /etc/s}]
  volumes: [{name: s, secret: {secretName: check-refresh}}]
Y
    $K wait --for=condition=Ready pod/check-refresh $N --timeout=90s >/dev/null 2>&1
    $K patch secret check-refresh $N -p '{"stringData":{"k":"lab-only-after"}}' >/dev/null
    seen=no
    for _ in $(seq 1 120); do
      [[ "$($K exec check-refresh $N -- cat /etc/s/k 2>/dev/null)" == lab-only-after ]] && { seen=yes; break; }
      sleep 2
    done
    var="$($K exec check-refresh $N -- printenv K 2>/dev/null)"
    $K delete pod/check-refresh secret/check-refresh $N --ignore-not-found --wait=true --timeout=60s >/dev/null 2>&1
    [[ "$seen" == yes && "$var" == lab-only-before ]] && echo refreshed || echo "file changed: $seen; variable unchanged: $([[ "$var" == lab-only-before ]] && echo yes || echo no)" ;;
  applycopy)   # kubectl apply of a Secret manifest leaves a copy of its values in an annotation; kubectl create does not
    $K delete secret check-applied check-created $N --ignore-not-found >/dev/null 2>&1
    cat <<Y | $K apply $N -f - >/dev/null 2>&1
apiVersion: v1
kind: Secret
metadata: {name: check-applied, $(labels check-applied)}
stringData: {value: lab-only-copy-marker}
Y
    $K create secret generic check-created $N --from-literal=value=lab-only-copy-marker >/dev/null 2>&1
    a="$($K get secret check-applied $N -o jsonpath='{.metadata.annotations}' 2>/dev/null | grep -c lab-only-copy-marker)"
    c="$($K get secret check-created $N -o jsonpath='{.metadata.annotations}' 2>/dev/null | grep -c lab-only-copy-marker)"
    $K delete secret check-applied check-created $N --ignore-not-found >/dev/null
    [[ "$a" == 1 && "$c" == 0 ]] && echo copy || echo "applied copies: $a; created copies: $c" ;;
  no-demo-left)   # the optional sections leave none of their demo objects behind
    for _ in $(seq 1 15); do
      n="$($K get secret,pod $N -o name 2>/dev/null | grep -E '/(check-|demo-secret$|demo-tls$|modes-demo$)' | wc -l | tr -d ' ')"
      [[ "$n" == 0 ]] && { echo clean; exit 0; }
      sleep 2
    done
    echo "$n demo objects left" ;;
  *) echo "usage: check.sh chain | tls | modes | refresh | applycopy | no-demo-left" >&2; exit 2 ;;
esac
