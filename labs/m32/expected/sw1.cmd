kubectl exec -n instavote deploy/vote -c vote -- sh -c 'echo "memory.swap.max: $(cat /sys/fs/cgroup/memory.swap.max)"; grep -E "^Swap(Total|Free)" /proc/meminfo'
