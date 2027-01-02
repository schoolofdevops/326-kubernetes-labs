kubectl get --raw /api/v1/nodes/k8s-lab-worker3/proxy/stats/summary | jq '.node.memory.availableBytes / 1048576 | floor'
