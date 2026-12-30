kubectl apply -f labs/m15/starter/replicaset-vote-demo.yaml
kubectl wait --for=jsonpath='{.status.readyReplicas}'=3 replicaset/vote-demo -n instavote --timeout=120s
kubectl get replicaset,pods -n instavote -l app.kubernetes.io/name=vote-demo
