kubectl get pods -n instavote -l batch.kubernetes.io/job-name=db-schema
kubectl logs job/db-schema -n instavote
