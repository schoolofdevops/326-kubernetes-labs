kubectl wait --for=jsonpath='{.status.lastScheduleTime}' cronjob/cleanup -n instavote --timeout=90s
kubectl get jobs -n instavote -o custom-columns='NAME:.metadata.name,BY_HAND:.metadata.annotations.cronjob\.kubernetes\.io/instantiate,SCHEDULED_FOR:.metadata.annotations.batch\.kubernetes\.io/cronjob-scheduled-timestamp'
