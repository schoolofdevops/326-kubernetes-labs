kubectl patch job batch -n instavote -p '{"spec":{"suspend":true}}'
sleep 6
kubectl get job batch -n instavote
kubectl get pods -n instavote -l batch.kubernetes.io/job-name=batch
