kubectl apply -f labs/m24/optional/deployment-vote-auto.yaml
kubectl rollout status deployment/vote-auto -n instavote --timeout=3m | tail -n 1
