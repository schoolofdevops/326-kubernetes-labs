kubectl exec deploy/db -n instavote -- psql -U instavote -d votes \
  -c 'TRUNCATE batch_log' \
  -c 'ALTER TABLE batch_log ADD PRIMARY KEY (partition)'
