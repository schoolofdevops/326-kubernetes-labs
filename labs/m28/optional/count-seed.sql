-- Counts the rows by kind: the seed rows of the Job and the votes cast through the web front end.
select count(*) filter (where voter_id like 'seed-old-%') as old,
       count(*) filter (where voter_id like 'seed-new-%') as new,
       count(*) filter (where voter_id not like 'seed-%') as real
from votes;
