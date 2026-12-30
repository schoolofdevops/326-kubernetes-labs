POD=$(kubectl get pod -n instavote -l app.kubernetes.io/name=vote -o jsonpath='{.items[0].metadata.name}')
for i in $(seq 1 60); do [ "$(kubectl exec $POD -n instavote -- cat /etc/vote/LOG_LEVEL)" = DEBUG ] && break; sleep 5; done
kubectl exec $POD -n instavote -- sh -c 'echo "file: $(cat /etc/vote/LOG_LEVEL)"; echo "variable: $LOG_LEVEL"'
