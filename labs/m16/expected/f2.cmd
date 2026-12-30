kubectl rollout undo deployment/vote -n instavote --to-revision=1
kubectl rollout status deployment/vote -n instavote | tail -n 1
