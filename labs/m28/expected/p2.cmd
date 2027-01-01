kubectl set resources deployment vote -n instavote --requests=cpu=50m,memory=64Mi
kubectl rollout status deployment/vote -n instavote --timeout=180s
