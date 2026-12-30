kubectl apply -f labs/m20/starter/cronjob-cleanup.yaml
kubectl get cronjob cleanup -n instavote
kubectl get cronjob cleanup -n instavote -o jsonpath='{.spec.concurrencyPolicy} {.spec.startingDeadlineSeconds} {.spec.suspend} {.spec.successfulJobsHistoryLimit} {.spec.failedJobsHistoryLimit}{"\n"}{.spec.jobTemplate.spec.template.spec.containers[0].env[?(@.name=="HOLD_SECONDS")].value}{"\n"}'
