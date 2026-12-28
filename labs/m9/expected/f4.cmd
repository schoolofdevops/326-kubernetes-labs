kubectl get service vote -n instavote -o jsonpath='{.spec.selector}{"\n"}'
