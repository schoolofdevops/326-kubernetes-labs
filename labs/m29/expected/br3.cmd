helm rollback pgdb 2 -n instavote && kubectl delete pod pgdb-postgres-0 -n instavote && kubectl wait --for=condition=Ready pod/pgdb-postgres-0 -n instavote --timeout=180s
