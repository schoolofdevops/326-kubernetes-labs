kubectl exec worker -c worker -n instavote -- wget -qO- --header 'Content-Type: application/json' --header 'X-Voter-ID: lab-m23-1' --post-data '{"choice":"cats"}' http://vote/vote
sleep 3
kubectl exec deploy/db -n instavote -- sh -c 'psql -U "$POSTGRES_USER" -d votes -c "select voter_id, choice from votes"'
