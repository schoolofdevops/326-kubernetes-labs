kubectl apply -f labs/m12/optional/pod-exit-code.yaml && kubectl wait --for=condition=Ready pod/exit-code-demo -n instavote --timeout=2m
