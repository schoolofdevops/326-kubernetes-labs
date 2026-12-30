kubectl exec deploy/db -n instavote -- psql -U instavote -d votes -c 'select * from schema_version'
