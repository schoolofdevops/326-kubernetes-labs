kubectl get job seed -n instavote -o json | jq '.spec.template.spec.containers[0].env[] | select(.name == "PGPASSWORD")'
