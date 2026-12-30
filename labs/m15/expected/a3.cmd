kubectl get pods -n instavote -l app.kubernetes.io/name=vote -o jsonpath='{.items[0].metadata.ownerReferences}' | jq
