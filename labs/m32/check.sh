#!/usr/bin/env bash
# Helper of checks.json, optional.checks.json and broken/checks.json: the checks that need more than one command. It reads the cluster only
# (never a file the page edits) and changes nothing. It never prints a Secret value. Output is captured into a variable first and then searched (S150).
# Usage: check.sh declared | qos | ready | no-pending | not-killed | limits-enforced | demos-gone | proof | nodes-normal | report-fits | report-running
# Prints one word on success and a short reason otherwise. Exit codes: 0 ran (read the output), 2 wrong call.
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
K="kubectl --context kind-k8s-lab"
N="-n instavote"
APP="app.kubernetes.io/part-of=instavote"
case "${1:-}" in
  declared)   # every container, init container and native sidecar of the application's pods has a cpu and memory request and limit (S126, S183: pods being deleted are skipped)
    bad="$($K get pods $N -l "$APP" -o json 2>/dev/null | jq -r '[.items[] | select(.metadata.deletionTimestamp == null) | .metadata.name as $p | ((.spec.containers // []) + (.spec.initContainers // []))[] | select((.resources.requests.cpu // "") == "" or (.resources.requests.memory // "") == "" or (.resources.limits.cpu // "") == "" or (.resources.limits.memory // "") == "") | $p + "/" + .name] | join(" ")')"
    n="$($K get pods $N -l "$APP" -o json 2>/dev/null | jq -r '[.items[] | select(.metadata.deletionTimestamp == null)] | length')"
    [ -z "$bad" ] && [ "$n" -ge 7 ] && echo declared || echo "pods: $n, without a full declaration: ${bad:-none}" ;;
  qos)   # the database is Guaranteed, the other four services are Burstable
    got="$($K get pods $N -l "$APP" -o json 2>/dev/null | jq -r '[.items[] | select(.metadata.deletionTimestamp == null) | (.metadata.labels["app.kubernetes.io/name"] + "=" + .status.qosClass)] | unique | join(" ")')"
    [ "$got" = "db=Guaranteed redis=Burstable result=Burstable vote=Burstable worker=Burstable" ] && echo classes || echo "got: $got" ;;
  ready)   # all five Deployments are available and the web front end has its three pods (waits up to 60 seconds on the fields: a pod that restarted under load becomes ready again)
    for _ in $(seq 1 30); do
      bad="$($K get deployments $N -o json 2>/dev/null | jq -r '[.items[] | select(.metadata.name != "report") | select((.status.readyReplicas // 0) != .spec.replicas or (.status.updatedReplicas // 0) != .spec.replicas) | .metadata.name] | join(" ")')"
      n="$($K get deployments $N -o json 2>/dev/null | jq -r '[.items[] | select(.metadata.name != "report")] | length')"
      v="$($K get deployment vote $N -o jsonpath='{.status.readyReplicas}' 2>/dev/null)"
      [ -z "$bad" ] && [ "$n" = 5 ] && [ "$v" = 3 ] && break
      sleep 2
    done
    [ -z "$bad" ] && [ "$n" = 5 ] && [ "$v" = 3 ] && echo ready || echo "deployments: $n, not ready: ${bad:-none}, vote ready: '$v'" ;;
  no-pending)   # no pod of the namespace waits for a node
    p="$($K get pods $N --field-selector=status.phase=Pending -o name 2>/dev/null | tr '\n' ' ')"
    [ -z "$p" ] && echo none || echo "pending: $p" ;;
  not-killed)   # no container of the application was last ended for lack of memory
    k="$($K get pods $N -l "$APP" -o json 2>/dev/null | jq -r '[.items[] | select(.metadata.deletionTimestamp == null) | .metadata.name as $p | (.status.containerStatuses // [])[] | select(.lastState.terminated.reason == "OOMKilled") | $p + "/" + .name] | join(" ")')"
    [ -z "$k" ] && echo none || echo "OOMKilled: $k" ;;
  limits-enforced)   # the kernel inside the web front end enforces what the spec says: cpu.max period quota 50000 (500m) and memory.max 268435456 (256Mi)
    out="$($K exec $N deploy/vote -c vote -- sh -c 'cut -d" " -f1 /sys/fs/cgroup/cpu.max; cat /sys/fs/cgroup/memory.max' 2>&1 | tr '\n' ' ')"
    [ "$out" = "50000 268435456 " ] && echo enforced || echo "cgroup: $out" ;;
  demos-gone)   # the throwaway pods and the Deployment report of the lab are removed
    d="$($K get pods $N -l lab.module=m32 -o name 2>/dev/null | tr '\n' ' ')$($K get deployment report $N -o name 2>/dev/null)"
    [ -z "$d" ] && echo gone || echo "left: $d" ;;
  nodes-normal)   # every node is Ready and schedulable, and the kubelet of each worker has its original eviction settings (no memory threshold)
    bad="$($K get nodes -o json 2>/dev/null | jq -r '[.items[] | select(.spec.unschedulable == true or ([.status.conditions[] | select(.type == "Ready" and .status == "True")] | length) == 0 or ([.spec.taints // [] | .[] | select(.key == "node.kubernetes.io/memory-pressure")] | length) > 0) | .metadata.name] | join(" ")')"
    cfg=""
    for n in k8s-lab-worker k8s-lab-worker2 k8s-lab-worker3; do
      m="$($K get --raw /api/v1/nodes/$n/proxy/configz 2>/dev/null | jq -r '.kubeletconfig.evictionHard["memory.available"] // "none"')"
      [ "$m" = none ] || cfg="$cfg $n=$m"
    done
    [ -z "$bad" ] && [ -z "$cfg" ] && echo normal || echo "nodes: ${bad:-ok}; memory threshold:${cfg:- none}" ;;
  report-fits)   # the ephemeral-storage limit of the Deployment report covers the 100 MB its pods write (128Mi or more)
    l="$($K get deployment report $N -o jsonpath='{.spec.template.spec.containers[0].resources.limits.ephemeral-storage}' 2>/dev/null)"
    case "$l" in *Mi) [ "${l%Mi}" -ge 128 ] && echo fits || echo "limit: $l" ;; *Gi) echo fits ;; "") echo "no limit" ;; *) echo "limit: $l" ;; esac ;;
  report-running)   # the Deployment report has its pod running and no evicted pod is left
    r="$($K get deployment report $N -o jsonpath='{.status.readyReplicas}' 2>/dev/null)"
    f="$($K get pods $N -l app=report --field-selector=status.phase=Failed -o name 2>/dev/null | tr '\n' ' ')"
    [ "$r" = 1 ] && [ -z "$f" ] && echo running || echo "ready: '$r', failed pods: ${f:-none}" ;;
  proof)   # one vote through the web front end is counted by the results page (both reached through kubectl port-forward; the pids are recorded and stopped)
    $K port-forward $N service/vote 18081:80 >/dev/null 2>&1 & p1=$!
    $K port-forward $N service/result 18082:80 >/dev/null 2>&1 & p2=$!
    sleep 3
    out="$(bash -c ". '$here/../tools/lib.sh'; cast_and_count http://127.0.0.1:18081 http://127.0.0.1:18082 20" 2>&1)"
    kill "$p1" "$p2" 2>/dev/null; wait "$p1" "$p2" 2>/dev/null
    case "$out" in *"count=1") echo counted ;; *) echo "not counted: $(echo "$out" | tail -n 1)" ;; esac ;;
  *) echo "usage: check.sh declared|qos|ready|no-pending|not-killed|limits-enforced|demos-gone|proof|nodes-normal|report-fits|report-running" >&2; exit 2 ;;
esac
