kubectl exec deploy/db -n instavote -- psql -U instavote -d votes \
  -c "select partition, count(*) as attempts from batch_attempts where run_id = '$(kubectl get job tally -n instavote -o jsonpath='{.metadata.uid}')' group by partition order by partition"
