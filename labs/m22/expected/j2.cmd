kubectl get pods -n instavote -l app.kubernetes.io/name=vote-private
kubectl rollout status deployment/vote-private -n instavote --timeout=20s 2>&1 | tail -n 2
