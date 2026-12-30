kubectl get $POD -n instavote -o jsonpath='{.status.containerStatuses[0].state}{"\n"}'
