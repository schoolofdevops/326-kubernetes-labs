kubectl exec deploy/db -n instavote -- psql -U instavote -d votes \
  -c 'CREATE TABLE batch_results (partition integer PRIMARY KEY, pod text NOT NULL, finished_at timestamptz NOT NULL DEFAULT now())' \
  -c 'CREATE TABLE batch_attempts (id serial PRIMARY KEY, run_id text NOT NULL, partition integer NOT NULL, pod text NOT NULL, started_at timestamptz NOT NULL DEFAULT now())'
