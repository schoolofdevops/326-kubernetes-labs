kubectl scale replicaset vote-demo -n instavote --replicas=5
kubectl wait --for=jsonpath='{.status.readyReplicas}'=5 replicaset/vote-demo -n instavote --timeout=120s
kubectl get replicaset vote-demo -n instavote
