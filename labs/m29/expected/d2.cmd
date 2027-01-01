kubectl exec psql-client -n instavote -- psql -c "create table releases (id serial primary key, note text)" -c "insert into releases (note) values ('first install')" -c "select * from releases"
