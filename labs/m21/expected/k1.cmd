kubectl apply -f labs/m21/optional/configmap-frozen.yaml -f labs/m21/optional/deployment-config-demo.yaml
kubectl rollout status deployment/config-demo -n instavote --timeout=2m | tail -n 1
kubectl exec deploy/config-demo -n instavote -- printenv LOG_LEVEL
