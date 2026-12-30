POD=$(kubectl get pods -n instavote -l app.kubernetes.io/name=vote -o jsonpath='{.items[?(@.status.containerStatuses[0].state.waiting.reason=="CreateContainerConfigError")].metadata.name}')
kubectl describe pod $POD -n instavote | sed -n '/^Events:/,$p'
