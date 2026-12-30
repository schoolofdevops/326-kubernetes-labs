kubectl apply -f labs/m20/optional/cronjob-zones.yaml
for i in $(seq 1 40); do [ -n "$(kubectl get cronjob zone-utc zone-plus12 -n instavote -o jsonpath='{.items[*].status.lastScheduleTime}')" ] && break; sleep 3; done
kubectl get cronjob zone-utc zone-plus12 -n instavote
