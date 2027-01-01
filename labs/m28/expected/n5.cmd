kubectl create job cleanup-now --from=cronjob/vote-cleanup -n instavote
kubectl wait --for=condition=complete job/cleanup-now -n instavote --timeout=120s
