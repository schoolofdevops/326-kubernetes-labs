kubectl apply -f labs/m15/solution/replicaset-vote-demo.yaml
kubectl get replicaset vote-demo -n instavote
kubectl get pods -n instavote -l app.kubernetes.io/name=vote-demo -o custom-columns='NAME:.metadata.name,OWNER:.metadata.ownerReferences[0].name'
