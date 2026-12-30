kubectl delete job batch -n instavote
kubectl apply -f labs/m18/starter/job-batch.yaml
sleep 6
kubectl get job batch -n instavote
