kubectl wait --for=delete $POD -n instavote --timeout=60s; echo "pod gone after $SECONDS seconds"
