kubectl apply -f labs/m22/starter/deployment-vote-private.yaml
kubectl rollout status deployment/vote-private -n instavote --timeout=3m | tail -n 1
