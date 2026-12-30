kubectl exec worker -c worker -n instavote -- wget -qO- --header 'Content-Type: application/json' --header 'X-Voter-ID: lab-m21-1' --post-data '{"choice":"cats"}' http://vote/vote
sleep 3
kubectl exec deploy/db -n instavote -- psql -U instavote -d votes -c "select voter_id, choice from votes where voter_id = 'lab-m21-1'"
