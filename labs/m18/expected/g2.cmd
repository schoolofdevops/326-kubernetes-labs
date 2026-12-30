kubectl get job db-index -n instavote
kubectl get pods -n instavote -l batch.kubernetes.io/job-name=db-index
