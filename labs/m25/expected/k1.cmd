kubectl apply -f labs/m25/optional/probe-demo.yaml
kubectl rollout status deployment/probe-demo -n instavote --timeout=3m
