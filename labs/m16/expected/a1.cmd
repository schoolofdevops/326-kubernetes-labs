kubectl get deployment vote -n instavote -o jsonpath='{.spec.strategy}' | jq
