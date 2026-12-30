old="$(kubectl get cronjob cleanup -n instavote -o jsonpath='{.status.active[0].name}')"
kubectl patch cronjob cleanup -n instavote -p '{"spec":{"concurrencyPolicy":"Replace"}}'
kubectl wait --for=delete job/"$old" -n instavote --timeout=90s
kubectl get cronjob cleanup -n instavote
kubectl get jobs -n instavote
