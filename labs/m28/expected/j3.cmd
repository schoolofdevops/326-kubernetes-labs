kubectl exec -n instavote deploy/redis -- redis-cli llen votes
kubectl get pods -n instavote -l app.kubernetes.io/name=worker
