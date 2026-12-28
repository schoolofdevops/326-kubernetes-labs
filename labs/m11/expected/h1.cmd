kubectl get events -n instavote --field-selector reason=Unhealthy --sort-by=.lastTimestamp | tail -n 5
