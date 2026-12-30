kubectl get nodes
kubectl get pods -n kube-system --field-selector spec.nodeName=k8s-lab-worker4
