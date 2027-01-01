kubectl exec votes-db-1 -n instavote -c postgres -- psql -d votes -c "create table ballots (id serial primary key, choice text)" -c "insert into ballots (choice) values ('cats')"
