kubectl set env cronjob/cleanup HOLD_SECONDS=200 -n instavote
for i in $(seq 1 60); do [ "$(kubectl get cronjob cleanup -n instavote -o jsonpath='{.status.active[*].name}' | wc -w | tr -d ' ')" -ge 2 ] && break; sleep 3; done
kubectl get cronjob cleanup -n instavote
kubectl get jobs -n instavote
