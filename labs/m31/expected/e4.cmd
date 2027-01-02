kubectl scale deployment/filler -n instavote --replicas=7
sleep 10
kubectl get pods -n instavote -l app=filler -o wide
