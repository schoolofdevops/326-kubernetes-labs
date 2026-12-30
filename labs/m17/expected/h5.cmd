kubectl apply -f labs/m17/solution/daemonset-node-agent.yaml
kubectl rollout status daemonset/node-agent -n instavote
