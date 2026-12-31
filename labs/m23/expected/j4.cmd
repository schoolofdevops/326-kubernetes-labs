kubectl apply -f labs/m23/broken/deployment-vote-banner.yaml
kubectl rollout status deployment/vote-banner -n instavote --timeout=3m | tail -n 1
kubectl exec deploy/vote-banner -n instavote -- ls -A /app
