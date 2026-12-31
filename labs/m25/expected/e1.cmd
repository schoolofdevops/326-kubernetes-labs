kubectl scale deployment/vote -n instavote --replicas=5
kubectl rollout status deployment/vote -n instavote --timeout=3m
kubectl get endpointslices -n instavote -l kubernetes.io/service-name=vote -o jsonpath='{range .items[*].endpoints[*]}{.targetRef.name}{"  "}{.addresses[0]}{"  ready="}{.conditions.ready}{"\n"}{end}'
