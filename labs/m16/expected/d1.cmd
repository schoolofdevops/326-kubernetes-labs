kubectl set image deployment/vote vote=localhost:5001/instavote/vote:v4 -n instavote
kubectl rollout pause deployment/vote -n instavote
sleep 8
kubectl get rs -n instavote -l app.kubernetes.io/name=vote -o custom-columns='NAME:.metadata.name,REVISION:.metadata.annotations.deployment\.kubernetes\.io/revision,DESIRED:.spec.replicas,READY:.status.readyReplicas,IMAGE:.spec.template.spec.containers[0].image'
