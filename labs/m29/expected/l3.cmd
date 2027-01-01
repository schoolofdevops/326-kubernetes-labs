helm list -A
kubectl get pods,service -n instavote-two
kubectl get pods,service -n instavote -l app.kubernetes.io/instance=pgdb
