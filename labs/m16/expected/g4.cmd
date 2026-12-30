kubectl rollout undo deployment/vote -n instavote
kubectl rollout status deployment/vote -n instavote | tail -n 1
