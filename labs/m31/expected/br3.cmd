pending=$(kubectl get pods -n instavote --field-selector=status.phase=Pending -o name | head -n 1)
kubectl describe $pending -n instavote | grep -A 6 '^Events:'
