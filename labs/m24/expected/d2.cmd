kubectl get configmap -n instavote -l app.kubernetes.io/name=vote -o custom-columns='NAME:.metadata.name,LOG_LEVEL:.data.LOG_LEVEL'
kubectl rollout undo deployment/vote -n instavote
kubectl rollout status deployment/vote -n instavote --timeout=3m | tail -n 1
kubectl get deployment vote -n instavote -o jsonpath='{.spec.template.spec.containers[0].envFrom[0].configMapRef.name}{"\n"}'
POD=$(kubectl get pods -n instavote -l app.kubernetes.io/name=vote -o json | jq -r '[.items[] | select(.metadata.deletionTimestamp == null)][0].metadata.name')
echo "$POD: LOG_LEVEL $(kubectl exec $POD -n instavote -- printenv LOG_LEVEL)"
