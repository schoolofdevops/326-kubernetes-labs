kubectl apply -f labs/app/checkpoints/m17/deployment-vote.yaml
kubectl get deployment vote -n instavote -o jsonpath='{.spec.progressDeadlineSeconds}{"\n"}'
