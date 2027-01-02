kubectl get pod -n instavote -l app.kubernetes.io/name=db -o json | jq '.items[0].spec.containers[0].resources'
