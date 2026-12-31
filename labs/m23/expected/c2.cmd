kubectl exec deploy/vote -n instavote -- sh -c 'printenv | grep -E "^(POD_|NODE_|MEMORY_)" | sort'
