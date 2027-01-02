kubectl get pod mem-hungry -n instavote -o jsonpath='{.status.containerStatuses[0].state.terminated.reason}{" exit code "}{.status.containerStatuses[0].state.terminated.exitCode}{"\n"}'
