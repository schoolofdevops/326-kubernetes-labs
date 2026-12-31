kubectl apply -f labs/m25/optional/named-demo.yaml
kubectl rollout status deployment/named-demo -n instavote --timeout=3m
