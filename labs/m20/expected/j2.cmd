kubectl get cronjob report -n instavote
kubectl exec deploy/db -n instavote -- psql -U instavote -d votes \
  -c "select count(*) as long_queries from pg_stat_activity where query like 'SELECT pg_sleep(240)%' and pid <> pg_backend_pid()"
