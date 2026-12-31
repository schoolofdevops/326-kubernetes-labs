BAD=$(kubectl get pods -n instavote -l app.kubernetes.io/name=vote -o json | jq -r '[.items[] | select(.status.containerStatuses[0].ready == false)][0].metadata.name')
for p in $(kubectl get pods -n instavote -l app.kubernetes.io/name=vote -o json | jq -r '.items[] | select(.metadata.deletionTimestamp == null) | .metadata.name'); do echo "$p: REDIS_HOST $(kubectl exec $p -n instavote -- printenv REDIS_HOST)"; done
echo "ConfigMap: REDIS_HOST $(kubectl get configmap vote-config -n instavote -o jsonpath='{.data.REDIS_HOST}')"
kubectl describe pod $BAD -n instavote | sed -n '/^Events:/,$p' | tail -n 2
