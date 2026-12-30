kubectl get job tally-append -n instavote
kubectl exec deploy/db -n instavote -- psql -U instavote -d votes -c 'select partition, count(*) as rows from batch_log group by partition order by partition'
