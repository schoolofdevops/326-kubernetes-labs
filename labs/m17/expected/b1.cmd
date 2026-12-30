kubectl apply -f labs/m17/starter/daemonset-node-agent.yaml
kubectl rollout status daemonset/node-agent -n instavote
kubectl get daemonset node-agent -n instavote
