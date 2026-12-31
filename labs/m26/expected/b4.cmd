for ip in $(kubectl get nodes -o jsonpath='{.items[*].status.addresses[?(@.type=="InternalIP")].address}'); do
  echo "node $ip:"; docker run --rm --network kind busybox:1.37.0 wget -qO- -T 5 http://$ip:30080/version
done
