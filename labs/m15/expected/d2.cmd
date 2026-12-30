kubectl scale replicaset vote-demo -n instavote --replicas=3
kubectl wait --for=jsonpath='{.status.replicas}'=3 replicaset/vote-demo -n instavote --timeout=120s
kubectl get pods -n instavote -l app.kubernetes.io/name=vote-demo
