kubectl get replicaset vote-guard -n instavote
kubectl get pods -n instavote -o custom-columns='NAME:.metadata.name,OWNER:.metadata.ownerReferences[0].name'
