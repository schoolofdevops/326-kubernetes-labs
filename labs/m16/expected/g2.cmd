kubectl rollout status deployment/vote -n instavote
kubectl get pods -n instavote -l app.kubernetes.io/name=vote
