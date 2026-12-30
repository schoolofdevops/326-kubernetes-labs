kubectl set image deployment/vote vote=localhost:5001/instavote/vote:v44 -n instavote
kubectl rollout status deployment/vote -n instavote --timeout=30s
kubectl get pods -n instavote -l app.kubernetes.io/name=vote
