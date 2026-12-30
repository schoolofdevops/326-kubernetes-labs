kubectl get job batch -n instavote
kubectl get pods -n instavote -l batch.kubernetes.io/job-name=batch
