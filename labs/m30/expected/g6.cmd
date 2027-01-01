kubectl wait --for=jsonpath='{.status.currentPrimary}'=votes-db-2 cluster/votes-db -n instavote --timeout=120s
kubectl get cluster votes-db -n instavote
