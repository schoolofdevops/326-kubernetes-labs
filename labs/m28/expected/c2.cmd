kubectl apply -f labs/m28/starter/deployment-worker.yaml
kubectl rollout status deployment/worker -n instavote --timeout=120s
kubectl delete pod worker -n instavote
kubectl get pods -n instavote -l app.kubernetes.io/name=worker
