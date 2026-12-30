kubectl apply -f labs/m13/starter/pod-vote-image.yaml && kubectl wait --for=condition=Ready pod/debug-image -n instavote --timeout=90s
