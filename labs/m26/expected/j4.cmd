kubectl get service vote-nodeport -n instavote
kubectl get endpointslices -n instavote -l kubernetes.io/service-name=vote-nodeport
kubectl get pods -n instavote -l app.kubernetes.io/name=vote
