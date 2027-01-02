kubectl get pod mem-demo -n instavote -o jsonpath='{.status.containerStatuses[0].state.terminated.reason}{" exit code "}{.status.containerStatuses[0].state.terminated.exitCode}{"\n"}'
kubectl get pods -n instavote -l app.kubernetes.io/part-of=instavote --no-headers | wc -l
