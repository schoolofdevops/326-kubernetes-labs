POD=$(kubectl get pods -n instavote -l app.kubernetes.io/name=vote -o json | jq -r '[.items[] | select(.metadata.deletionTimestamp == null)][0].metadata.name')
kubectl label pod $POD -n instavote app.kubernetes.io/version=v3-canary --overwrite
kubectl patch configmap vote-config -n instavote -p '{"data":{"LOG_LEVEL":"DEBUG"}}'
kubectl patch pod $POD -n instavote --subresource resize -p '{"spec":{"containers":[{"name":"vote","resources":{"limits":{"memory":"384Mi"}}}]}}'
for i in $(seq 1 60); do
  kubectl exec $POD -n instavote -- sh -c 'grep -q v3-canary /etc/vote/podinfo/labels && [ "$(cat /etc/vote/LOG_LEVEL)" = DEBUG ] && [ "$(cat /etc/vote/podinfo/memory_limit_mib)" = 384 ]' 2>/dev/null && break
  sleep 5
done
kubectl exec $POD -n instavote -- sh -c 'echo "release:   file $(grep version /etc/vote/podinfo/labels), variable $POD_VERSION"; echo "log level: file $(cat /etc/vote/LOG_LEVEL), variable $LOG_LEVEL"; echo "memory:    file $(cat /etc/vote/podinfo/memory_limit_mib) MiB, variable $MEMORY_LIMIT_MIB MiB"'
