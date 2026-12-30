kubectl get $POD -n instavote -o jsonpath='{.status.phase}{"\n"}{range .status.conditions[*]}{.type}{"="}{.status}{"\n"}{end}'
