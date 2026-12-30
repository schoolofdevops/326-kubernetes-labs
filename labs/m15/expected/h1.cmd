kubectl apply -f labs/m15/solution/replicaset-vote-demo.yaml
kubectl wait --for=jsonpath='{.status.readyReplicas}'=3 replicaset/vote-demo -n instavote --timeout=120s
kubectl delete replicaset vote-demo -n instavote --cascade=orphan
