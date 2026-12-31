LB_IP=$(kubectl get service vote-lb -n instavote -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
for i in $(seq 1 10); do docker run --rm --network kind busybox:1.37.0 wget -qO- -T 5 http://$LB_IP/version && break; sleep 2; done
