kubectl get events -n instavote --field-selector reason=Unhealthy | grep 'statuscode: 503' | tail -n 1
kubectl get deployment vote -n instavote -o jsonpath='{range .status.conditions[*]}{.type}={.status} {.reason}{"\n"}{end}'
