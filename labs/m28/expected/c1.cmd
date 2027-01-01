kubectl get pod worker -n instavote -o json | jq '.metadata.ownerReferences // "no owner"'
