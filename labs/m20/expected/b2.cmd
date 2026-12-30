kubectl create job cleanup-now --from=cronjob/cleanup -n instavote
kubectl wait --for=condition=complete job/cleanup-now -n instavote --timeout=90s
kubectl logs job/cleanup-now -n instavote
