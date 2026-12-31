POD=$(kubectl get pods -n instavote -l app.kubernetes.io/name=vote-private --field-selector=status.phase=Pending -o jsonpath='{.items[0].metadata.name}')
kubectl describe pod $POD -n instavote | sed -n '/^Events:/,$p'
