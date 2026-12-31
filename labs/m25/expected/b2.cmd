kubectl get service,endpointslices -n instavote -l app.kubernetes.io/name=redis
kubectl get pods -n instavote -l app.kubernetes.io/name=redis -o wide
