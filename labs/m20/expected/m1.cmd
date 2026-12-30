kubectl apply -f labs/m20/optional/cronjob-missed.yaml
kubectl wait --for=jsonpath='{.status.lastScheduleTime}' cronjob/missed -n instavote --timeout=90s
kubectl patch cronjob missed -n instavote -p '{"spec":{"suspend":true}}'
