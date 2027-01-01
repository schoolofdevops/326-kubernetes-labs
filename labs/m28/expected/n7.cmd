kubectl delete cronjob vote-cleanup -n instavote
kubectl delete job seed -n instavote
kubectl exec -i -n instavote deploy/db -- sh -c 'psql -U "$POSTGRES_USER" -d votes' < labs/m28/optional/delete-seed.sql
kubectl get jobs,cronjobs -n instavote
