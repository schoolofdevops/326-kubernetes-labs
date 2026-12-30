kubectl delete "$(kubectl get pods -n instavote -l app.kubernetes.io/name=vote-demo -o name | head -n 1)" -n instavote
kubectl get pods -n instavote -l app.kubernetes.io/name=vote-demo
