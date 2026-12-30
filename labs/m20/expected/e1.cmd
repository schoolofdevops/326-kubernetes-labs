kubectl patch cronjob cleanup -n instavote -p '{"spec":{"suspend":true}}'
kubectl get cronjob cleanup -n instavote
kubectl delete jobs -l app.kubernetes.io/name=cleanup -n instavote
kubectl get jobs -n instavote
