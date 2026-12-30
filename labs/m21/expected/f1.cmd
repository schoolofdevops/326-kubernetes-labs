kubectl patch configmap vote-config -n instavote -p '{"data":{"LOG_LEVEL":"DEBUG"}}'
kubectl exec deploy/vote -n instavote -- printenv LOG_LEVEL
