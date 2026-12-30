kubectl apply -f labs/m17/starter/daemonset-node-agent.yaml
kubectl rollout status daemonset/node-agent -n instavote
kubectl get pods -n instavote -l app.kubernetes.io/name=node-agent --field-selector spec.nodeName=k8s-lab-worker3
