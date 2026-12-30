sleep 125
kubectl patch cronjob missed -n instavote -p '{"spec":{"suspend":false}}'
sleep 5
kubectl get jobs -n instavote -l app.kubernetes.io/name=missed -o custom-columns='NAME:.metadata.name,SCHEDULED_FOR:.metadata.annotations.batch\.kubernetes\.io/cronjob-scheduled-timestamp'
