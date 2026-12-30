kubectl delete replicaset vote-demo -n instavote
kubectl wait --for=delete pod -n instavote -l app.kubernetes.io/name=vote-demo --timeout=120s
kubectl get pods -n instavote -l app.kubernetes.io/name=vote-demo
