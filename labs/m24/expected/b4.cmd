kubectl apply -f labs/m24/starter/configmap-vote.yaml -f labs/m24/starter/deployment-vote.yaml
kubectl rollout status deployment/vote -n instavote --timeout=3m | tail -n 1
