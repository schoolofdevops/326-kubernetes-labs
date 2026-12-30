kubectl apply -f labs/m21/broken/deployment-vote.yaml
kubectl rollout status deployment/vote -n instavote --timeout=3m | tail -n 1
