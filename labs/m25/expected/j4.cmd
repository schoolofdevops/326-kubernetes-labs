IP=$(kubectl get pods -n instavote -l app.kubernetes.io/name=vote -o jsonpath='{.items[0].status.podIP}')
kubectl exec worker -c worker -n instavote -- wget -qO- -T 5 http://$IP:8080/version
kubectl get service vote -n instavote -o jsonpath='port={.spec.ports[0].port} targetPort={.spec.ports[0].targetPort}{"\n"}'
