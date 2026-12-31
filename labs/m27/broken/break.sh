#!/usr/bin/env bash
# Writes labs/m27/work-pod-dnsutils-broken.yaml (a copy of the finished debug pod with one setting added) and applies it as the Pod dnsutils-broken in the
# namespace instavote. The pod runs; the name server it was told to use is not one that exists. It waits until the pod is Ready. Nothing in the output names the fault.
# Usage: break.sh
# Exit codes: 0 applied, 1 the pod did not become ready in time, 2 the tools are not usable.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_kubectl
require_context "$LAB_CLUSTER"
sed -e 's/name: dnsutils$/name: dnsutils-broken/' -e 's/app.kubernetes.io\/name: dnsutils$/app.kubernetes.io\/name: dnsutils-broken/' \
  -e 's/^  terminationGracePeriodSeconds: 1$/  terminationGracePeriodSeconds: 1\n  dnsPolicy: None\n  dnsConfig:\n    nameservers: ["10.96.0.99"]\n    searches: ["instavote.svc.cluster.local", "svc.cluster.local", "cluster.local"]\n    options:\n      - name: ndots\n        value: "5"/' \
  "$here/../solution/pod-dnsutils.yaml" > "$here/../work-pod-dnsutils-broken.yaml"
kubectl delete pod dnsutils-broken -n instavote --ignore-not-found --now >/dev/null 2>&1 || true
kubectl apply -f "$here/../work-pod-dnsutils-broken.yaml" >/dev/null
kubectl wait --for=condition=Ready pod/dnsutils-broken -n instavote --timeout=120s >/dev/null || { echo "the pod did not become ready"; exit 1; }
echo "fault applied"
