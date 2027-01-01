helm rollback pgdb 2 -n instavote
kubectl get pods -n instavote -l app.kubernetes.io/instance=pgdb
kubectl get pod pgdb-postgres-0 -n instavote -o jsonpath='{.spec.containers[0].image}{"\n"}'
