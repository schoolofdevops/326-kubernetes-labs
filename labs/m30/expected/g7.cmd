kubectl wait --for=jsonpath='{.status.readyInstances}'=2 cluster/votes-db -n instavote --timeout=300s
kubectl get pods -n instavote -l cnpg.io/cluster=votes-db -L cnpg.io/instanceRole
