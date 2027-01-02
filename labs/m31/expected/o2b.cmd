kubectl get pod qos-pod-level -n instavote -o jsonpath='{.status.qosClass}{"\n"}{.spec.resources}{"\n"}'
kubectl exec qos-pod-level -n instavote -c first -- sh -c 'cat /sys/fs/cgroup/memory.max /sys/fs/cgroup/cpu.max'
