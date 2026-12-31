kubectl apply -f labs/m24/supplied/configmap-vote-v2.yaml -f labs/m24/starter/deployment-vote.yaml
kubectl rollout status deployment/vote -n instavote --timeout=3m | tail -n 1
POD=$(kubectl get pods -n instavote -l app.kubernetes.io/name=vote -o json | jq -r '[.items[] | select(.metadata.deletionTimestamp == null)][0].metadata.name')
echo "$POD: LOG_LEVEL $(kubectl exec $POD -n instavote -- printenv LOG_LEVEL)"
