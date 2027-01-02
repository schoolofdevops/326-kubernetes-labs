kubectl apply -f labs/m31/starter/deployment-worker.yaml
kubectl rollout status deployment/worker -n instavote --timeout=180s
