kubectl exec deploy/vote -n instavote -- sh -c 'printenv | grep -E "^(POD_|NODE_|MEMORY_)" || echo "no variable tells the program its pod, namespace or node"'
