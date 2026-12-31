kubectl get deployment vote -n instavote -o json | jq '.spec.template.metadata.annotations'
for p in $(kubectl get pods -n instavote -l app.kubernetes.io/name=vote -o json | jq -r '.items[] | select(.metadata.deletionTimestamp == null) | .metadata.name'); do echo "$p: LOG_LEVEL $(kubectl exec $p -n instavote -- printenv LOG_LEVEL)"; done
