kubectl apply -f labs/m18/starter/job-db-schema.yaml
kubectl wait --for=condition=complete job/db-schema -n instavote --timeout=120s
kubectl get job db-schema -n instavote
