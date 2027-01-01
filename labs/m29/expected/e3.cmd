kubectl exec psql-client -n instavote -- psql -c "insert into releases (note) values ('after upgrade')" -c "select * from releases"
