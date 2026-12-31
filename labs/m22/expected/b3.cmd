kubectl get secret db-credentials -n instavote -o jsonpath='{.data.password}'; echo
kubectl get secret db-credentials -n instavote -o jsonpath='{.data.password}' | base64 -d; echo
