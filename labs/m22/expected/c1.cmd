kubectl apply -f labs/m22/supplied/configmap-db.yaml -f labs/m22/starter/deployment-db.yaml
kubectl rollout status deployment/db -n instavote --timeout=3m | tail -n 1
