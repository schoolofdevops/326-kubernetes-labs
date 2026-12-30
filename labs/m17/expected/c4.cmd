kubectl label node k8s-lab-worker3 lab.local/node-agent=enabled
kubectl rollout status daemonset/node-agent -n instavote
kubectl get pods -n instavote -l app.kubernetes.io/name=node-agent -o custom-columns='NAME:.metadata.name,NODE:.spec.nodeName,IMAGE:.spec.containers[0].image,READY:.status.containerStatuses[0].ready'
