kubectl exec deploy/db -n instavote -- psql -U instavote -d votes -c '\dt'
