kubectl exec psql-client -n instavote -- psql -c "select count(*) from releases"
