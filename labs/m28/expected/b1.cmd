kubectl apply -f labs/m28/supplied/configmap-result.yaml
kubectl get configmap result-config -n instavote -o jsonpath='{.data}{"\n"}'
kubectl describe secret db-credentials -n instavote
