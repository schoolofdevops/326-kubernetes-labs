kubectl delete job db-index -n instavote
kubectl apply -f labs/m18/broken/job-db-index.yaml
kubectl wait --for=condition=complete job/db-index -n instavote --timeout=120s
kubectl logs job/db-index -n instavote
