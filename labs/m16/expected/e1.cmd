kubectl apply -f labs/m16/starter/deployment-vote.yaml
kubectl get deployment vote -n instavote -o jsonpath='{.spec.strategy.rollingUpdate}{"\n"}'
kubectl rollout history deployment/vote -n instavote
