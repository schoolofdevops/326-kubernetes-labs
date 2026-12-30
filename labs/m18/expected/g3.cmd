kubectl logs -n instavote -l batch.kubernetes.io/job-name=db-index --tail=3
kubectl get job db-index -n instavote -o jsonpath='{range .status.conditions[*]}{.type}={.reason}{"\n"}{end}'
