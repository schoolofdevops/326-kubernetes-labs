P="$(kubectl get pods -n instavote -l app.kubernetes.io/name=vote -o name | head -n 1)"; echo "pod: $P"
kubectl get endpointslices -n instavote -l kubernetes.io/service-name=vote -o jsonpath='{range .items[*].endpoints[*]}{.targetRef.name} ready={.conditions.ready}{"\n"}{end}'
