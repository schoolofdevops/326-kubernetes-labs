kubectl replace --force -f labs/m13/work-pod-wrong-command.yaml && kubectl wait --for=condition=Ready pod/debug-command -n instavote --timeout=90s && labs/m13/verify.sh broken
