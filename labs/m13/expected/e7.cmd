kubectl replace --force -f labs/m13/starter/pod-vote-restarts.yaml && kubectl wait --for=condition=Ready pod/debug-restarts -n instavote --timeout=90s
