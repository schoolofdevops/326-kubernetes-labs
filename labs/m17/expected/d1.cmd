kubectl label node k8s-lab-control-plane lab.local/node-agent=enabled
sleep 5
kubectl get daemonset node-agent -n instavote
