#!/usr/bin/env bash
# Helper of checks.json and optional.checks.json: the checks that need more than one command. Each case changes the cluster the way
# a lab section would, watches the DaemonSet node-agent, and puts the cluster back as the page leaves it (agent on every node,
# solution file applied), so it does not depend on what the walk left behind.
# Usage: check.sh label | taint | ondelete | addnode
# Prints "ok" on success and a short reason otherwise.
# Exit codes: 0 ran (read the output), 2 wrong call.
set -uo pipefail
K="kubectl --context kind-k8s-lab"
N="-n instavote"
SEL="app.kubernetes.io/name=node-agent"
SOL=labs/m17/solution/daemonset-node-agent.yaml
W3=k8s-lab-worker3
# live (not terminating) agent pods, as "node image" lines
agents() { $K get pods $N -l $SEL -o json | jq -r '.items[] | select(.metadata.deletionTimestamp == null) | "\(.spec.nodeName) \(.spec.containers[0].image) \(.status.phase)"'; }
on_node() { agents | awk -v n="$1" '$1 == n' | wc -l | tr -d ' '; }
total_nodes() { $K get nodes --no-headers | wc -l | tr -d ' '; }
settle() { $K rollout status daemonset/node-agent $N --timeout=120s >/dev/null 2>&1; }
restore() {
  $K taint nodes --all lab.local/maintenance- >/dev/null 2>&1
  $K label nodes --all lab.local/node-agent=enabled --overwrite >/dev/null 2>&1
  $K patch daemonset node-agent $N -p '{"spec":{"updateStrategy":{"type":"RollingUpdate"}}}' >/dev/null 2>&1
  $K apply -f "$SOL" >/dev/null 2>&1; settle || return 1
  for _ in $(seq 1 60); do
    [[ "$(agents | wc -l | tr -d ' ')" == "$(total_nodes)" && "$($K get pods $N -l $SEL -o json | jq '[.items[] | select(.metadata.deletionTimestamp != null)] | length')" == 0 ]] && return 0; sleep 1
  done; return 1
}
case "${1:-}" in
  label)   # a node without the label has no agent pod; labelling it brings one, without any change to the DaemonSet
    restore || { echo "not at the end state of the page"; exit 0; }
    $K label node $W3 lab.local/node-agent- >/dev/null
    gone=no; for _ in $(seq 1 60); do [[ "$(on_node $W3)" == 0 ]] && gone=yes && break; sleep 1; done
    others="$(agents | awk -v n="$W3" '$1 != n' | wc -l | tr -d ' ')"
    $K label node $W3 lab.local/node-agent=enabled >/dev/null
    back=no; for _ in $(seq 1 90); do [[ "$(agents | awk -v n="$W3" '$1 == n && $3 == "Running"' | wc -l | tr -d ' ')" == 1 ]] && back=yes && break; sleep 1; done
    restore
    [[ "$gone" == yes && "$back" == yes && "$others" == "$(( $(total_nodes) - 1 ))" ]] && echo ok || echo "gone=$gone back=$back pods-on-other-nodes=$others" ;;
  taint)   # a taint the pod does not tolerate keeps a new agent pod away; a toleration brings it back
    restore || { echo "not at the end state of the page"; exit 0; }
    $K taint nodes $W3 lab.local/maintenance=true:NoSchedule --overwrite >/dev/null
    $K delete pod $N -l $SEL --field-selector spec.nodeName=$W3 --wait=true >/dev/null 2>&1
    sleep 6
    missing="$(on_node $W3)"; desired="$($K get daemonset node-agent $N -o jsonpath='{.status.desiredNumberScheduled}')"
    $K apply -f labs/m17/broken/daemonset-node-agent.yaml >/dev/null
    back=no; for _ in $(seq 1 90); do [[ "$(agents | awk -v n="$W3" '$1 == n && $3 == "Running"' | wc -l | tr -d ' ')" == 1 ]] && back=yes && break; sleep 1; done
    restore
    [[ "$missing" == 0 && "$desired" == "$(( $(total_nodes) - 1 ))" && "$back" == yes ]] && echo ok || echo "pods-on-node=$missing desired=$desired back=$back" ;;
  ondelete) # with OnDelete a template change replaces no pod until the pod is deleted
    restore || { echo "not at the end state of the page"; exit 0; }
    $K patch daemonset node-agent $N -p '{"spec":{"updateStrategy":{"type":"OnDelete","rollingUpdate":null}}}' >/dev/null
    $K set image daemonset/node-agent agent=busybox:1.36.1 $N >/dev/null
    sleep 8
    old="$(agents | awk '$2 == "busybox:1.37.0"' | wc -l | tr -d ' ')"
    $K delete pod $N -l $SEL --field-selector spec.nodeName=k8s-lab-worker --wait=true >/dev/null 2>&1
    new=no; for _ in $(seq 1 60); do [[ "$(agents | awk '$1 == "k8s-lab-worker" && $2 == "busybox:1.36.1" && $3 == "Running"' | wc -l | tr -d ' ')" == 1 ]] && new=yes && break; sleep 1; done
    still="$(agents | awk '$2 == "busybox:1.37.0"' | wc -l | tr -d ' ')"
    restore
    [[ "$old" == "$(total_nodes)" && "$new" == yes && "$still" == "$(( $(total_nodes) - 1 ))" ]] && echo ok || echo "old-before-delete=$old new-on-worker=$new old-after=$still" ;;
  addnode) # a node that joins gets the agent as soon as it carries the label, with no change to the DaemonSet
    restore || { echo "not at the end state of the page"; exit 0; }
    labs/m17/optional/add-node.sh add >/dev/null 2>&1 || { labs/m17/optional/add-node.sh remove >/dev/null 2>&1; echo "the node did not join"; exit 0; }
    sleep 5
    before="$(on_node k8s-lab-worker4)"
    $K label node k8s-lab-worker4 lab.local/node-agent=enabled >/dev/null
    got=no; for _ in $(seq 1 90); do [[ "$(agents | awk '$1 == "k8s-lab-worker4" && $3 == "Running"' | wc -l | tr -d ' ')" == 1 ]] && got=yes && break; sleep 1; done
    labs/m17/optional/add-node.sh remove >/dev/null 2>&1
    restore
    [[ "$before" == 0 && "$got" == yes ]] && echo ok || echo "pods-before-label=$before pod-after-label=$got" ;;
  *) echo "usage: check.sh label | taint | ondelete | addnode" >&2; exit 2 ;;
esac
