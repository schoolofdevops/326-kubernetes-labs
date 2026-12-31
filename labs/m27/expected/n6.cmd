sleep 30
kubectl exec -n instavote ndots-one -- getent hosts kube-dns.kube-system.svc.cluster.local
sleep 3
kubectl logs -n kube-system -l k8s-app=kube-dns --tail=-1 --since=25s | grep 'kube-dns.kube-system.svc.cluster.local' | grep -o '"[A-Z]* IN [^ ]*' | sort | uniq -c
