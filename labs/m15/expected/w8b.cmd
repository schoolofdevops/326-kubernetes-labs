O="$(kubectl get pods -n instavote -l app.kubernetes.io/name=vote-demo -o name | head -n 1)"; echo "orphan: $O"
kubectl delete "$O" -n instavote
