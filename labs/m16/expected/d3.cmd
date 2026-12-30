kubectl rollout resume deployment/vote -n instavote
kubectl rollout status deployment/vote -n instavote | tail -n 1
kubectl get rs -n instavote -l app.kubernetes.io/name=vote -o custom-columns='NAME:.metadata.name,REVISION:.metadata.annotations.deployment\.kubernetes\.io/revision,DESIRED:.spec.replicas,READY:.status.readyReplicas,IMAGE:.spec.template.spec.containers[0].image'
