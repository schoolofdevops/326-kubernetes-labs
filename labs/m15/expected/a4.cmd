kubectl delete "$(kubectl get pods -n instavote -l app.kubernetes.io/name=vote -o name | head -n 1)" -n instavote --wait=false
kubectl get pods -n instavote -l app.kubernetes.io/name=vote
