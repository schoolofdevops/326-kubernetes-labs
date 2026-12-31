kubectl wait --for=condition=Ready pod/worker -n instavote --timeout=3m
kubectl get pods -n instavote
