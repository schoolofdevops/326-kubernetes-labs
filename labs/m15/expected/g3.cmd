kubectl get replicaset vote-guard -n instavote -o jsonpath='{.spec.selector.matchLabels}{"\n"}'
