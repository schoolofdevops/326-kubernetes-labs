kubectl get pod -n instavote -l app.kubernetes.io/name=vote -o json | jq -r '.items[0].spec.volumes[] | .name + ": " + (keys - ["name"] | join(","))'
