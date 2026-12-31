kubectl get service db -n instavote -o jsonpath='{.spec.clusterIP}{"\n"}'
