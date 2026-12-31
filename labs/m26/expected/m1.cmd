kubectl apply -f labs/m26/optional/probe-src.yaml
kubectl rollout status deployment/probe-src -n instavote --timeout=3m
