kubectl apply -f labs/app/checkpoints/m17/deployment-vote.yaml
kubectl rollout status deployment/vote -n instavote | tail -n 1
kubectl get deployment vote -n instavote -o jsonpath='{.spec.strategy}{"\n"}'
