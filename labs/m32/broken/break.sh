#!/usr/bin/env bash
# The fault of the break-and-fix section: creates the Deployment report in instavote. Its pod writes a 100 MB file into the container's own
# writable layer and then sleeps, and its ephemeral-storage limit is 64Mi, so the kubelet evicts the pod; the ReplicaSet starts another one, and
# another. Nothing in the output names the fault. It waits until the first evicted pod (phase Failed) exists.
# Usage: break.sh
# Exit codes: 0 applied, 1 no evicted pod appeared in time, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl
require_context "$LAB_CLUSTER"
kubectl apply -f - >/dev/null <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: report
  namespace: instavote
  labels:
    lab.module: m32
spec:
  replicas: 1
  selector:
    matchLabels:
      app: report
  template:
    metadata:
      labels:
        app: report
        lab.module: m32
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: report
          image: busybox:1.37.0
          command: ["sh", "-c", "dd if=/dev/zero of=/tmp/report.dat bs=1M count=100 2>/dev/null; echo report written; sleep 3600"]
          resources:
            requests:
              cpu: 10m
              memory: 32Mi
              ephemeral-storage: 32Mi
            limits:
              cpu: 200m
              memory: 256Mi
              ephemeral-storage: 64Mi
EOF
wait_for 240 "the kubelet to evict the first pod of the Deployment report" bash -c '[[ -n "$(kubectl get pods -n instavote -l app=report --field-selector=status.phase=Failed -o name)" ]]'
echo "change applied"
