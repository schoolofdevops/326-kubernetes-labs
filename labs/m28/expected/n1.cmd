kubectl apply -f labs/m28/optional/job-seed.yaml
kubectl wait --for=condition=complete job/seed -n instavote --timeout=120s
