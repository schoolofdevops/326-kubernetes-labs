IP=$(kubectl get $POD -n instavote -o jsonpath='{.status.podIP}'); (kubectl logs -f $POD -n instavote > labs/m12/work-log.txt 2>&1 &)
(kubectl exec worker -c worker -n instavote -- wget -qO- -T 40 "http://$IP:8080/load?duration=8&intensity=1" > labs/m12/work-slow.txt 2>&1 &)
sleep 2; echo "slow request sent to $IP"
