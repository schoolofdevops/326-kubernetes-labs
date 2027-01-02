AVAILABLE=$(kubectl get --raw /api/v1/nodes/k8s-lab-worker3/proxy/stats/summary | jq '.node.memory.availableBytes / 1048576 | floor')
docker exec k8s-lab-worker3 sh -c "cp /var/lib/kubelet/config.yaml /var/lib/kubelet/config.yaml.orig && sed -i 's/^evictionHard:/evictionHard:\\n  memory.available: $((AVAILABLE - 200))Mi/' /var/lib/kubelet/config.yaml && systemctl restart kubelet"
for i in $(seq 1 30); do kubectl get --raw /api/v1/nodes/k8s-lab-worker3/proxy/healthz >/dev/null 2>&1 && break; sleep 2; done
