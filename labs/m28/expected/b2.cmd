kubectl apply -f labs/m28/starter/deployment-result.yaml -f labs/m28/starter/service-result.yaml
kubectl rollout status deployment/result -n instavote --timeout=120s
