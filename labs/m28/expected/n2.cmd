kubectl exec -i -n instavote deploy/db -- sh -c 'psql -U "$POSTGRES_USER" -d votes' < labs/m28/optional/count-seed.sql
