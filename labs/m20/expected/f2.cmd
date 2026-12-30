kubectl create job cleanup-final --from=cronjob/cleanup -n instavote
kubectl wait --for=condition=complete job/cleanup-final -n instavote --timeout=90s
kubectl logs job/cleanup-final -n instavote
kubectl delete job cleanup-final -n instavote
