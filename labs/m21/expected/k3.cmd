kubectl apply -f labs/m21/optional/configmap-frozen-v2.yaml
kubectl patch deployment config-demo -n instavote --type=json -p '[{"op":"replace","path":"/spec/template/spec/containers/0/envFrom/0/configMapRef/name","value":"vote-config-v2"}]'
kubectl rollout status deployment/config-demo -n instavote --timeout=2m | tail -n 1
kubectl exec deploy/config-demo -n instavote -- printenv LOG_LEVEL
