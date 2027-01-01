WPOD=$(kubectl get pods -n instavote -l app.kubernetes.io/name=worker -o json | jq -r '.items[] | select(.metadata.deletionTimestamp == null) | .metadata.name' | head -1)
kubectl logs $WPOD -n instavote -c wait-for-db --tail=3
