kubectl delete job tally-append -n instavote
kubectl apply -f labs/m19/broken/job-tally-append.yaml
kubectl wait --for=condition=complete job/tally-append -n instavote --timeout=150s
kubectl exec deploy/db -n instavote -- psql -U instavote -d votes -c 'select partition, count(*) as rows from batch_log group by partition order by partition'
