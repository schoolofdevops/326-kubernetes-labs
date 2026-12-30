kubectl apply -f labs/m19/optional/job-tally-quorum.yaml
kubectl wait --for=condition=complete job/tally-quorum -n instavote --timeout=120s
kubectl get job tally-quorum -n instavote
