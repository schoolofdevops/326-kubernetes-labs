kubectl delete replicaset vote-guard -n instavote --cascade=orphan
kubectl get pods -n instavote -o custom-columns='NAME:.metadata.name,OWNER:.metadata.ownerReferences[0].name'
