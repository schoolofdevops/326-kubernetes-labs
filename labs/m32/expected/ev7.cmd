docker exec k8s-lab-worker3 sh -c 'cp /var/lib/kubelet/config.yaml.orig /var/lib/kubelet/config.yaml && rm /var/lib/kubelet/config.yaml.orig && systemctl restart kubelet'
for i in $(seq 1 30); do kubectl get --raw /api/v1/nodes/k8s-lab-worker3/proxy/healthz >/dev/null 2>&1 && break; sleep 2; done
kubectl uncordon k8s-lab-worker3
kubectl delete pods -n instavote -l lab.module=m32
