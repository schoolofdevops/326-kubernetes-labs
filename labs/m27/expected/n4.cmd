kubectl exec -n instavote ndots-default -- cat /etc/resolv.conf | grep options
kubectl exec -n instavote ndots-one -- cat /etc/resolv.conf | grep options
