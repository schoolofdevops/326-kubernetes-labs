kubectl wait --for=condition=complete job -l app.kubernetes.io/name=cleanup -n instavote --timeout=90s
kubectl patch cronjob cleanup -n instavote -p '{"spec":{"successfulJobsHistoryLimit":1}}'
kubectl wait --for=delete job/cleanup-now -n instavote --timeout=60s
kubectl get jobs -n instavote
