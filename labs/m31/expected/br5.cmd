kubectl apply -f labs/m31/starter/deployment-vote.yaml
kubectl rollout status deployment/vote -n instavote --timeout=180s
