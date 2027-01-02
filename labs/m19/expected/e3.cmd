kubectl exec deploy/db -n instavote -- psql -U instavote -d votes \
  -c "select partition, count(*) as copies from batch_results group by partition having count(*) > 1"
