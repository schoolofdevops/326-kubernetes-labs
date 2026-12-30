kubectl get deployment vote -n instavote -v=8 2>&1 | grep -E '"Request"|Accept:|"Response" status'
