kubectl exec deploy/db -n instavote -- psql -U instavote -d votes \
  -c "select note, floor(extract(epoch from now() - created_at) / 86400)::int as days_old from audit_log order by days_old"
