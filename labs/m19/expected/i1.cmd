kubectl apply -f labs/m19/optional/job-tally-limits.yaml
kubectl wait --for=condition=failed job/tally-limits -n instavote --timeout=150s
kubectl get job tally-limits -n instavote
