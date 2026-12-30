kubectl patch configmap vote-config-v1 -n instavote -p '{"data":{"LOG_LEVEL":"DEBUG"}}'
kubectl patch configmap vote-config-v1 -n instavote -p '{"immutable":false}'
