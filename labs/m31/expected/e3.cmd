kubectl scale deployment/filler -n instavote --replicas=3
kubectl rollout status deployment/filler -n instavote --timeout=120s
kubectl describe nodes | grep -E '^Name:|^  cpu '
