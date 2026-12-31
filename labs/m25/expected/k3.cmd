POD=$(kubectl get pods -n instavote -l app.kubernetes.io/name=probe-demo -o jsonpath='{.items[0].metadata.name}')
kubectl exec $POD -n instavote -- rm /tmp/ready
for i in $(seq 1 90); do [ "$(kubectl get pod $POD -n instavote -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}')" = False ] && break; sleep 1; done
kubectl get pods -n instavote -l app.kubernetes.io/name=probe-demo
