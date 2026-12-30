kubectl apply -f labs/m21/supplied/configmap-db.yaml -f labs/m21/supplied/configmap-worker.yaml -f labs/m21/supplied/deployment-db.yaml
kubectl rollout status deployment/db -n instavote --timeout=3m | tail -n 1
