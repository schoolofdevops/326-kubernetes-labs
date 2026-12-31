kubectl create secret generic demo-secret-created -n instavote --from-literal=value=lab-only-demo-value
kubectl get secret demo-secret-created -n instavote -o jsonpath='{.metadata.annotations}' | grep -c lab-only-demo-value
