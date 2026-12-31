kubectl logs deploy/vote-banner -n instavote | grep -E 'ModuleNotFoundError|failed to boot'
kubectl exec deploy/vote -n instavote -- ls -A /app
