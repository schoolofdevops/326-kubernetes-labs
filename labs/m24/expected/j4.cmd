kubectl apply -f labs/m24/solution/configmap-vote.yaml
kubectl scale deployment/vote -n instavote --replicas=3
kubectl rollout restart deployment/vote -n instavote
kubectl rollout status deployment/vote -n instavote --timeout=3m | tail -n 1
