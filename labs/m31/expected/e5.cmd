kubectl get events -n instavote --field-selector reason=FailedScheduling -o custom-columns='REASON:.reason,MESSAGE:.message'
