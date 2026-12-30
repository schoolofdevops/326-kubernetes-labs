kubectl replace --force -f labs/m13/starter/pod-vote-crash.yaml && kubectl wait --for=condition=Ready pod/debug-crash -n instavote --timeout=90s
