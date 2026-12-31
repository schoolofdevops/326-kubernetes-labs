for i in $(seq 1 30); do [ -n "$(kubectl get service vote-lb -n instavote -o jsonpath='{.status.loadBalancer.ingress[0].ip}')" ] && break; sleep 1; done
kubectl get service vote-lb -n instavote
