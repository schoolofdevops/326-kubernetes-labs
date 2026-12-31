kubectl apply -f labs/m22/solution/deployment-vote-private.yaml
kubectl rollout status deployment/vote-private -n instavote --timeout=3m | tail -n 1
kubectl patch serviceaccount default -n instavote --type=json -p '[{"op":"remove","path":"/imagePullSecrets"}]'
