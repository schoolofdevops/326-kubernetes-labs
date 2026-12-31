kubectl exec -n instavote dnsutils-broken -- cat /etc/resolv.conf
kubectl get service kube-dns -n kube-system -o jsonpath='{.spec.clusterIP}{"\n"}'
