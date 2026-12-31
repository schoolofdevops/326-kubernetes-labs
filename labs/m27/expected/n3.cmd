kubectl apply -f labs/m27/optional/pods-ndots.yaml
kubectl wait --for=condition=Ready pod/ndots-default pod/ndots-one -n instavote --timeout=120s
