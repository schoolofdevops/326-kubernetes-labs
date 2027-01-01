kubectl exec -n instavote deploy/db -- sh -c 'psql -U "$POSTGRES_USER" -d votes -c "select voter_id, choice from votes order by id desc limit 3"'
