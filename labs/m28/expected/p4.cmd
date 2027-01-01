kubectl patch deployment result -n instavote --type=json -p='[{"op":"replace","path":"/spec/template/spec/containers/0/readinessProbe/httpGet/path","value":"/nope"}]'
kubectl rollout status deployment/result -n instavote --timeout=30s
kubectl get pods -n instavote -l app.kubernetes.io/name=result
