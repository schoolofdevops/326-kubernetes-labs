POD_IP=$(kubectl get pod -n instavote -l app.kubernetes.io/name=redis -o json | jq -r '.items[] | select(.metadata.deletionTimestamp == null) | .status.podIP' | head -1)
echo "pod address: $POD_IP"
kubectl exec -n instavote dnsutils -- dig +short "$(echo $POD_IP | tr . -).instavote.pod.cluster.local"
