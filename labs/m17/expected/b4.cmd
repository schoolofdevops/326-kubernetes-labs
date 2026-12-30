kubectl get pods -n instavote -l app.kubernetes.io/name=node-agent -o jsonpath='{.items[0].spec.tolerations[*].key}{"\n"}'
kubectl get pods -n instavote -l app.kubernetes.io/name=node-agent -o jsonpath='{.items[0].spec.affinity.nodeAffinity.requiredDuringSchedulingIgnoredDuringExecution.nodeSelectorTerms[0].matchFields[0]}{"\n"}'
