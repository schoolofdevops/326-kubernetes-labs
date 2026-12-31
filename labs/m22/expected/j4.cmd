kubectl patch serviceaccount default -n instavote -p '{"imagePullSecrets":[{"name":"registry-login"}]}'
kubectl delete pod $POD -n instavote
kubectl rollout status deployment/vote-private -n instavote --timeout=3m | tail -n 1
