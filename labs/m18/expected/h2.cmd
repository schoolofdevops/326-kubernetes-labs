kubectl get job too-slow -n instavote -o jsonpath='{range .status.conditions[*]}{.type}={.reason}: {.message}{"\n"}{end}'
kubectl get pods -n instavote -l batch.kubernetes.io/job-name=too-slow
