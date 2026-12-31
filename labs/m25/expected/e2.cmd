kubectl scale deployment/vote -n instavote --replicas=3
for i in $(seq 1 30); do kubectl get endpointslices -n instavote -l kubernetes.io/service-name=vote -o jsonpath='{.items[*].endpoints[*].conditions.terminating}' | grep -q true && break; sleep 1; done
kubectl get endpointslices -n instavote -l kubernetes.io/service-name=vote -o jsonpath='{range .items[*].endpoints[*]}{.targetRef.name}{"  ready="}{.conditions.ready}{"  serving="}{.conditions.serving}{"  terminating="}{.conditions.terminating}{"\n"}{end}'
