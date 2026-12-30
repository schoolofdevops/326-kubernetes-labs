kubectl apply -f labs/m20/broken/cronjob-report.yaml
kubectl delete jobs -l app.kubernetes.io/name=report -n instavote
kubectl get cronjob report -n instavote
