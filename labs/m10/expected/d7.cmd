kubectl exec deploy/db -n instavote -- psql -U instavote -d votes -c 'select voter_id, choice from votes'
