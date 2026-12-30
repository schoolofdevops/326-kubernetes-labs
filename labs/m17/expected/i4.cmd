kubectl label node k8s-lab-worker4 lab.local/node-agent=enabled
sleep 8
kubectl get pods -n instavote -l app.kubernetes.io/name=node-agent -o custom-columns='NAME:.metadata.name,NODE:.spec.nodeName,IMAGE:.spec.containers[0].image,READY:.status.containerStatuses[0].ready'
