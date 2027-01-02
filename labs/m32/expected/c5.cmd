kubectl exec mem-steady -n instavote -- sh -c 'cat /sys/fs/cgroup/memory.max /sys/fs/cgroup/memory.peak; cat /sys/fs/cgroup/memory.events'
