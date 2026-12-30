kubectl exec deploy/db -n instavote -- psql -U instavote -d votes \
  -c 'CREATE TABLE audit_log (id serial PRIMARY KEY, note text NOT NULL, created_at timestamptz NOT NULL)' \
  -c "INSERT INTO audit_log (note, created_at) SELECT 'entry ' || d, now() - make_interval(days => d) FROM unnest(ARRAY[0,1,2,3,4,8,9,10,12,30]) AS d"
