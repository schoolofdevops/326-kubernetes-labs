kubectl exec $POD -n instavote -- rm /tmp/ready
for i in $(seq 1 90); do [ "$(kubectl get pod $POD -n instavote -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}')" = False ] && break; sleep 1; done
kubectl get endpointslices -n instavote -l kubernetes.io/service-name=probe-demo-all -o jsonpath='{range .items[*].endpoints[*]}{.targetRef.name}{"  ready="}{.conditions.ready}{"  serving="}{.conditions.serving}{"\n"}{end}'
