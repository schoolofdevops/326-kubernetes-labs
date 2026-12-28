kubectl exec $POD -n instavote -- sh -c 'for p in $(ls /proc | grep -E "^[0-9]+$"); do [ "$p" != "$$" ] && [ "$p" != 1 ] && kill -STOP $p 2>/dev/null; done; echo stopped'
