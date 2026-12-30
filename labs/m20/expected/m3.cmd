kubectl patch cronjob missed -n instavote -p '{"spec":{"suspend":true,"startingDeadlineSeconds":10}}'
sleep 65
until [ "$(date +%S)" -ge 20 ] && [ "$(date +%S)" -le 40 ]; do sleep 1; done
kubectl patch cronjob missed -n instavote -p '{"spec":{"suspend":false}}'
sleep 5
kubectl get cronjob missed -n instavote
kubectl get jobs -n instavote -l app.kubernetes.io/name=missed -o custom-columns='NAME:.metadata.name,SCHEDULED_FOR:.metadata.annotations.batch\.kubernetes\.io/cronjob-scheduled-timestamp'
