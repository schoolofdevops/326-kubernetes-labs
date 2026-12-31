kubectl label pod $POD -n instavote app.kubernetes.io/version=v3 --overwrite
kubectl patch configmap vote-config -n instavote -p '{"data":{"LOG_LEVEL":"INFO"}}'
kubectl patch pod $POD -n instavote --subresource resize -p '{"spec":{"containers":[{"name":"vote","resources":{"limits":{"memory":"256Mi"}}}]}}'
