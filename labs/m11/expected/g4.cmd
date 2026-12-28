kubectl exec deploy/db -n instavote -- pg_isready -U instavote -d votes
