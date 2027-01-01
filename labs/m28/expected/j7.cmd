kubectl apply -f labs/m28/work-service-db.yaml
kubectl delete service database -n instavote
kubectl rollout status deployment/worker -n instavote --timeout=120s
