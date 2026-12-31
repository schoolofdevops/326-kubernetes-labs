for i in $(seq 1 30); do SRC_IP=$(kubectl get service probe-src -n instavote -o jsonpath='{.status.loadBalancer.ingress[0].ip}'); [ -n "$SRC_IP" ] && break; sleep 1; done
kubectl get service probe-src -n instavote -o jsonpath='{.spec.externalTrafficPolicy}{"\n"}'
for i in $(seq 1 3); do docker run --rm --network kind busybox:1.37.0 sh -c "hostname -i; for i in 1 2 3 4 5 6 7 8 9 10; do wget -qO- -T 5 http://$SRC_IP/ >/dev/null && break; sleep 2; done"; done
