kubectl apply -f labs/m13/supplied/pod-noshell.yaml && kubectl wait --for=condition=Ready pod/debug-noshell -n instavote --timeout=60s
