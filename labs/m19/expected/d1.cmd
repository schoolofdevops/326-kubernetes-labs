kubectl exec deploy/db -n instavote -- psql -U instavote -d votes \
  -c "select partition, pod, to_char(finished_at, 'HH24:MI:SS') as finished from batch_results order by partition"
