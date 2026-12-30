kubectl taint nodes k8s-lab-worker3 lab.local/maintenance-
kubectl apply -f labs/m17/solution/daemonset-node-agent.yaml
kubectl rollout status daemonset/node-agent -n instavote
