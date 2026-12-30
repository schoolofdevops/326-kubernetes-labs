kubectl get events -n instavote --field-selector involvedObject.name=${POD#pod/} -o custom-columns='REASON:.reason,MESSAGE:.message'
