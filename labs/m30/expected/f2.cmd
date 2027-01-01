kubectl get cluster votes-db -n instavote -o json | jq -r '.status.conditions[] | .type + "=" + .status + "  " + .reason'
