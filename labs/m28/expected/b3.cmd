kubectl get pods,service -n instavote -l app.kubernetes.io/name=result
until kubectl logs deploy/result -n instavote | grep -q 'Result service started'; do sleep 1; done
kubectl logs deploy/result -n instavote
