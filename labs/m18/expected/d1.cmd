kubectl apply -f labs/m18/starter/job-db-schema.yaml
kubectl wait --for=delete job/db-schema -n instavote --timeout=120s
kubectl get jobs -n instavote
