#!/usr/bin/env bash
# Helper of checks.json, optional.checks.json and broken/checks.json: the checks that need more than one command or a wait.
# Every case that creates something creates it under its own name (check-*) and removes it again, so no case depends on the order of the
# walk. A case that waits waits with a bounded loop. A case NEVER prints a Secret value or a token: it compares inside the script and
# prints one word.
# Usage: check.sh selfinfo | files | merged | chain | mountover | clash | subpath | token | banner | no-demo-left
# Prints one word on success and a short reason otherwise. Exit codes: 0 ran (read the output), 2 wrong call.
set -uo pipefail
K="kubectl --context kind-k8s-lab"
N="-n instavote"
IMG="busybox:1.37.0"
VOTE="localhost:5001/instavote/vote:v3"
labels() { echo "labels: {app.kubernetes.io/name: $1, app.kubernetes.io/part-of: instavote}"; }
pod1() { $K get pods $N -l app.kubernetes.io/name=vote -o json | jq -r '[.items[] | select(.metadata.deletionTimestamp == null and .status.phase == "Running")][0].metadata.name // empty'; }
case "${1:-}" in
  selfinfo)   # a running pod of vote reports its own name, namespace, node and memory limit, and they match the API
    p="$(pod1)"; [[ -n "$p" ]] || { echo "no running vote pod"; exit 0; }
    got="$($K exec "$p" $N -- sh -c 'echo "$POD_NAME|$POD_NAMESPACE|$NODE_NAME|$MEMORY_LIMIT_MIB"' 2>/dev/null)"
    want="$p|instavote|$($K get pod "$p" $N -o jsonpath='{.spec.nodeName}')|256"
    [[ "$got" == "$want" ]] && echo selfinfo || echo "pod reports: $got; the API says: $want" ;;
  files)   # the directory /etc/vote holds the settings of the ConfigMap and the files about the pod, side by side
    p="$(pod1)"; [[ -n "$p" ]] || { echo "no running vote pod"; exit 0; }
    for _ in $(seq 1 15); do
      out="$($K exec "$p" $N -- sh -c 'echo "$(cat /etc/vote/REDIS_HOST)|$(grep -c "app.kubernetes.io/name=\"vote\"" /etc/vote/podinfo/labels)|$(cat /etc/vote/podinfo/memory_limit_mib)"' 2>/dev/null)"
      [[ "$out" == "redis|1|256" ]] && { echo files; exit 0; }
      sleep 2
    done
    echo "files read: $out" ;;
  merged)   # a projected volume merges a ConfigMap, a Secret and the downward API into one directory
    $K delete pod/check-merged $N --ignore-not-found --wait=true --timeout=60s >/dev/null 2>&1
    cat <<Y | $K apply $N -f - >/dev/null 2>&1
apiVersion: v1
kind: Pod
metadata: {name: check-merged, $(labels check-merged)}
spec:
  terminationGracePeriodSeconds: 1
  containers:
    - name: c
      image: $IMG
      command: [sleep, "3600"]
      volumeMounts: [{name: m, mountPath: /etc/m, readOnly: true}]
  volumes:
    - name: m
      projected:
        defaultMode: 0440
        sources:
          - configMap: {name: vote-config}
          - secret: {name: db-credentials}
          - downwardAPI: {items: [{path: podinfo/name, fieldRef: {fieldPath: metadata.name}}]}
Y
    $K wait --for=condition=Ready pod/check-merged $N --timeout=90s >/dev/null 2>&1
    out="$($K exec check-merged $N -- sh -c 'cd /etc/m; echo "$(ls | tr "\n" " ")|$(cat podinfo/name)|$(cat username)|$(stat -L -c %a password)"' 2>&1)"
    $K delete pod/check-merged $N --ignore-not-found --wait=true --timeout=60s >/dev/null 2>&1
    [[ "$out" == "LOG_LEVEL REDIS_HOST REDIS_PORT password podinfo username |check-merged|instavote|440" ]] && echo merged || echo "merged read: ${out//$'\n'/ }" ;;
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
  mountover)   # a ConfigMap mounted over a folder hides what the image holds there; a subPath mount adds one file beside it
    $K delete pod/check-over pod/check-sub configmap/check-over $N --ignore-not-found --wait=true --timeout=60s >/dev/null 2>&1
    cat <<Y | $K apply $N -f - >/dev/null 2>&1
apiVersion: v1
kind: ConfigMap
metadata: {name: check-over, $(labels check-over)}
data: {banner.txt: lab-only-banner}
---
apiVersion: v1
kind: Pod
metadata: {name: check-over, $(labels check-over)}
spec:
  terminationGracePeriodSeconds: 1
  containers:
    - {name: c, image: $VOTE, command: [sleep, "3600"], volumeMounts: [{name: b, mountPath: /app}]}
  volumes: [{name: b, configMap: {name: check-over}}]
---
apiVersion: v1
kind: Pod
metadata: {name: check-sub, $(labels check-over)}
spec:
  terminationGracePeriodSeconds: 1
  containers:
    - {name: c, image: $VOTE, command: [sleep, "3600"], volumeMounts: [{name: b, mountPath: /app/banner.txt, subPath: banner.txt}]}
  volumes: [{name: b, configMap: {name: check-over}}]
Y
    $K wait --for=condition=Ready pod/check-over pod/check-sub $N --timeout=90s >/dev/null 2>&1
    a="$($K exec check-over $N -- sh -c 'ls /app | tr "\n" " "' 2>&1)"
    b="$($K exec check-sub $N -- sh -c 'ls /app | tr "\n" " "' 2>&1)"
    $K delete pod/check-over pod/check-sub configmap/check-over $N --ignore-not-found --wait=true --timeout=60s >/dev/null 2>&1
    [[ "$a" == "banner.txt " && "$b" == *app.py*banner.txt* ]] && echo mountover || echo "over: $a; subPath: $b" ;;
  clash)   # two sources with the same file name: the later source wins; two items with the same path are refused
    $K delete pod/check-clash configmap/check-clash $N --ignore-not-found --wait=true --timeout=60s >/dev/null 2>&1
    cat <<Y | $K apply $N -f - >/dev/null 2>&1
apiVersion: v1
kind: ConfigMap
metadata: {name: check-clash, $(labels check-clash)}
data: {username: from-the-configmap}
---
apiVersion: v1
kind: Pod
metadata: {name: check-clash, $(labels check-clash)}
spec:
  terminationGracePeriodSeconds: 1
  containers:
    - {name: c, image: $IMG, command: [sleep, "3600"], volumeMounts: [{name: b, mountPath: /etc/b}]}
  volumes: [{name: b, projected: {sources: [{configMap: {name: check-clash}}, {secret: {name: db-credentials}}]}}]
Y
    $K wait --for=condition=Ready pod/check-clash $N --timeout=90s >/dev/null 2>&1
    v="$($K exec check-clash $N -- cat /etc/b/username 2>&1)"
    $K delete pod/check-clash configmap/check-clash $N --ignore-not-found --wait=true --timeout=60s >/dev/null 2>&1
    r="$($K apply --dry-run=server -f labs/m23/optional/pod-clash-paths.yaml 2>&1)"
    [[ "$v" == instavote && "$r" == *"conflicting duplicate paths"* ]] && echo clash || echo "file holds the Secret value: $([[ "$v" == instavote ]] && echo yes || echo no); refused: $([[ "$r" == *conflicting* ]] && echo yes || echo no)" ;;
  subpath)   # a ConfigMap folder mount follows a change; a subPath mount of the same file does not (waits up to four minutes)
    $K delete pod/check-subpath configmap/check-subpath $N --ignore-not-found --wait=true --timeout=60s >/dev/null 2>&1
    cat <<Y | $K apply $N -f - >/dev/null 2>&1
apiVersion: v1
kind: ConfigMap
metadata: {name: check-subpath, $(labels check-subpath)}
data: {f: before}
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
      volumeMounts: [{name: b, mountPath: /etc/dir}, {name: b, mountPath: /etc/one, subPath: f}]
  volumes: [{name: b, configMap: {name: check-subpath}}]
Y
    $K wait --for=condition=Ready pod/check-subpath $N --timeout=90s >/dev/null 2>&1
    $K patch configmap check-subpath $N -p '{"data":{"f":"after"}}' >/dev/null
    seen=no
    for _ in $(seq 1 120); do
      [[ "$($K exec check-subpath $N -- cat /etc/dir/f 2>/dev/null)" == after ]] && { seen=yes; break; }
      sleep 2
    done
    sub="$($K exec check-subpath $N -- cat /etc/one 2>/dev/null)"
    $K delete pod/check-subpath configmap/check-subpath $N --ignore-not-found --wait=true --timeout=60s >/dev/null 2>&1
    [[ "$seen" == yes && "$sub" == before ]] && echo subpath || echo "folder changed: $seen; subPath file: $sub" ;;
  token)   # a projected service account token has the audience and the expiry asked for; it is never read, only its file is looked at
    $K delete pod/check-token $N --ignore-not-found --wait=true --timeout=60s >/dev/null 2>&1
    cat <<Y | $K apply $N -f - >/dev/null 2>&1
apiVersion: v1
kind: Pod
metadata: {name: check-token, $(labels check-token)}
spec:
  terminationGracePeriodSeconds: 1
  containers: [{name: c, image: $IMG, command: [sleep, "3600"], volumeMounts: [{name: t, mountPath: /var/run/t}]}]
  volumes: [{name: t, projected: {sources: [{serviceAccountToken: {path: token, audience: check-aud, expirationSeconds: 600}}]}}]
Y
    $K wait --for=condition=Ready pod/check-token $N --timeout=90s >/dev/null 2>&1
    spec="$($K get pod check-token $N -o jsonpath='{.spec.volumes[0].projected.sources[0].serviceAccountToken.audience}|{.spec.volumes[0].projected.sources[0].serviceAccountToken.expirationSeconds}')"
    size="$($K exec check-token $N -- sh -c 'wc -c < /var/run/t/token' 2>/dev/null | tr -d ' ')"
    fs="$($K exec check-token $N -- sh -c 'mount | grep " /var/run/t " | cut -d" " -f1' 2>/dev/null)"
    $K delete pod/check-token $N --ignore-not-found --wait=true --timeout=60s >/dev/null 2>&1
    [[ "$spec" == "check-aud|600" && "$size" =~ ^[0-9]+$ && "$size" -gt 100 && "$fs" == tmpfs ]] && echo token || echo "spec: $spec; file bytes: $size; fs: $fs" ;;
  banner)   # the repaired vote-banner has the program and the banner side by side, and the banner file is a subPath mount
    p="$($K get pods $N -l app.kubernetes.io/name=vote-banner -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)"
    out="$($K exec "$p" $N -- sh -c 'ls -A /app | tr "\n" " "' 2>&1)"
    sp="$($K get deployment vote-banner $N -o jsonpath='{.spec.template.spec.containers[0].volumeMounts[?(@.mountPath=="/app/banner.txt")].subPath}' 2>/dev/null)"
    [[ "$out" == *app.py* && "$out" == *banner.txt* && "$sp" == banner.txt ]] && echo banner || echo "files: $out; subPath: $sp" ;;
  no-demo-left)   # the lab and its optional sections leave none of their demo objects behind
    for _ in $(seq 1 15); do
      n="$($K get pod,configmap,deployment $N -o name 2>/dev/null | grep -E '/(check-|projected-demo$|token-demo$|clash-demo$|vote-banner$|banner$)' | wc -l | tr -d ' ')"
      [[ "$n" == 0 ]] && { echo clean; exit 0; }
      sleep 2
    done
    echo "$n demo objects left" ;;
  *) echo "usage: check.sh selfinfo | files | merged | chain | mountover | clash | subpath | token | banner | no-demo-left" >&2; exit 2 ;;
esac
