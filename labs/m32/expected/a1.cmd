kubectl exec -n instavote deploy/vote -- sh -c 'cat /sys/fs/cgroup/cpu.max /sys/fs/cgroup/memory.max; grep -E "^(nr_periods|nr_throttled)" /sys/fs/cgroup/cpu.stat'
