kubectl apply -f labs/m22/optional/secret-demo.yaml
kubectl get secret demo-secret -n instavote -o jsonpath='{.metadata.annotations}' | grep -c lab-only-demo-value
