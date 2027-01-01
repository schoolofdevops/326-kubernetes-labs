kubectl get cluster votes-db -n instavote
kubectl get pods -n instavote -l cnpg.io/cluster=votes-db -L cnpg.io/instanceRole
