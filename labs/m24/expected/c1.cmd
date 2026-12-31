kubectl patch configmap vote-config -n instavote -p '{"data":{"LOG_LEVEL":"INFO"}}'
kubectl rollout restart deployment/vote -n instavote
kubectl rollout status deployment/vote -n instavote --timeout=3m | tail -n 1
