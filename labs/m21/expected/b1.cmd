kubectl create configmap sample -n instavote --from-literal=LOG_LEVEL=INFO --from-file=labs/m21/supplied/app.properties
kubectl describe configmap sample -n instavote
