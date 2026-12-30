kubectl exec prefix-demo -n instavote -- sh -c 'echo "the shell reads: [$APP_max-conns]"; echo "printenv reads: $(printenv APP_max-conns)"'
kubectl get events -n instavote --field-selector involvedObject.name=prefix-demo,reason=InvalidEnvironmentVariableNames
