for i in $(seq 1 90); do [ "$(kubectl get endpointslices -n instavote -l kubernetes.io/service-name=probe-demo -o jsonpath='{.items[*].endpoints[?(@.conditions.ready==false)].addresses[0]}' | wc -w)" -eq 1 ] && break; sleep 1; done
kubectl get endpointslices -n instavote -l kubernetes.io/service-name=probe-demo -o jsonpath='{range .items[*].endpoints[*]}{.targetRef.name}{"  ready="}{.conditions.ready}{"  serving="}{.conditions.serving}{"  terminating="}{.conditions.terminating}{"\n"}{end}'
kubectl get endpointslices -n instavote -l kubernetes.io/service-name=probe-demo
