kubectl delete job tally -n instavote
kubectl apply -f labs/m19/starter/job-tally.yaml
kubectl wait --for=condition=failed job/tally -n instavote --timeout=150s
kubectl get job tally -n instavote
