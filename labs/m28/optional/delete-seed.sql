-- Removes the seed rows that are left, so the table holds only the votes cast through the web front end.
delete from votes where voter_id like 'seed-%';
