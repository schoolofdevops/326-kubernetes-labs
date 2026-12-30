kubectl delete pod -n instavote -l app.kubernetes.io/name=node-agent --field-selector spec.nodeName=k8s-lab-worker
kubectl wait --for=condition=Ready pod -l app.kubernetes.io/name=node-agent -n instavote --timeout=60s
