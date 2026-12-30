kubectl get events -n instavote --field-selector involvedObject.name=vote-demo --sort-by=.lastTimestamp
