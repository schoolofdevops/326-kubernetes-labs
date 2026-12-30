kubectl apply -f labs/m21/starter/configmap-vote.yaml
kubectl rollout restart deployment/vote -n instavote
kubectl rollout status deployment/vote -n instavote --timeout=3m | tail -n 1
kubectl exec deploy/vote -n instavote -- sh -c 'echo "file: $(cat /etc/vote/LOG_LEVEL)"; echo "variable: $LOG_LEVEL"'
