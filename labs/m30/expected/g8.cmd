kubectl exec votes-db-2 -n instavote -c postgres -- psql -d votes -c "select * from ballots"
