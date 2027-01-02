sleep 20
kubectl exec cpu-demo -n instavote -- sh -c 'cat /sys/fs/cgroup/cpu.max; grep -E "^(nr_periods|nr_throttled)" /sys/fs/cgroup/cpu.stat'
