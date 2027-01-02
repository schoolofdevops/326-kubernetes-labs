kubectl get pods -n instavote -l app.kubernetes.io/name=vote-demo -o custom-columns='NAME:.metadata.name,OWNER:.metadata.ownerReferences[0].name,READY:.status.containerStatuses[0].ready'
