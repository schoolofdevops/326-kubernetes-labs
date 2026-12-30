kubectl describe pod debug-crash -n instavote | grep -E 'State:|Reason:|Exit Code:|Restart Count:'
