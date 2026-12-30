kubectl wait --for=delete job/db-schema -n instavote --timeout=120s
kubectl get jobs -n instavote
kubectl exec deploy/db -n instavote -- psql -U instavote -d votes -c 'select version from schema_version'
