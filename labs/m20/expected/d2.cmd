kubectl patch cronjob cleanup -n instavote -p '{"spec":{"concurrencyPolicy":"Forbid"}}'
for i in $(seq 1 40); do kubectl get events -n instavote --field-selector reason=JobAlreadyActive -o name | grep -q . && break; sleep 3; done
kubectl get events -n instavote --field-selector reason=JobAlreadyActive
kubectl get cronjob cleanup -n instavote
