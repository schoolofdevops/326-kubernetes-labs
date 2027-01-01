date -u +%T; SECONDS=0; kubectl delete $POD -n instavote --wait=false; sleep 3; kubectl get $POD -n instavote
