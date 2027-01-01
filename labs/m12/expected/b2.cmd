date -u +%T; SECONDS=0; kubectl delete $POD -n instavote; echo "pod gone after $SECONDS seconds"
