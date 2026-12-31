kubectl exec $POD -n instavote -- touch /tmp/ready
for i in $(seq 1 90); do [ "$(kubectl get pod $POD -n instavote -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}')" = True ] && break; sleep 1; done
for i in $(seq 1 90); do [ "$(kubectl get endpointslices -n instavote -l kubernetes.io/service-name=probe-demo -o jsonpath='{.items[*].endpoints[?(@.conditions.ready==true)].addresses[0]}' | wc -w)" -eq 3 ] && break; sleep 1; done
kubectl get endpointslices -n instavote -l kubernetes.io/service-name=probe-demo -o jsonpath='{range .items[*].endpoints[*]}{.targetRef.name}{"  ready="}{.conditions.ready}{"\n"}{end}'
