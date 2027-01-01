kubectl exec psql-client -n instavote -- psql -c "select * from releases"
kubectl get pod pgdb-postgres-0 -n instavote -o jsonpath='{.spec.containers[0].image}{"\n"}'
helm history pgdb -n instavote
