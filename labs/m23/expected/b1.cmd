kubectl apply -f labs/m23/starter/pod-projected-demo.yaml
kubectl wait --for=condition=Ready pod/projected-demo -n instavote --timeout=90s
