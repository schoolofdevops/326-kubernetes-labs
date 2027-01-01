kubectl get cluster votes-db -n instavote
kubectl get pods,pvc,svc,secret -n instavote -l cnpg.io/cluster=votes-db
