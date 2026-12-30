kubectl apply -f labs/m18/starter/job-db-schema.yaml
kubectl get job db-schema -n instavote -o jsonpath='backoffLimit={.spec.backoffLimit} activeDeadlineSeconds={.spec.activeDeadlineSeconds} ttlSecondsAfterFinished={.spec.ttlSecondsAfterFinished}{"\n"}'
