kubectl get pod token-demo -n instavote -o json | jq -c '.spec.volumes[] | select(.name=="lab-token") | .projected.sources[0].serviceAccountToken'
kubectl get pod -n instavote -l app.kubernetes.io/name=vote -o json | jq -c '.items[0].spec.volumes[] | select(.name | startswith("kube-api-access")) | .projected.sources[0].serviceAccountToken | {expirationSeconds}'
