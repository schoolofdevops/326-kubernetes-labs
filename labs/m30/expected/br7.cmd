kubectl apply -f labs/m30/starter/cluster-votes.yaml
kubectl wait --for=jsonpath='{.status.readyInstances}'=2 cluster/votes-db -n instavote --timeout=300s
