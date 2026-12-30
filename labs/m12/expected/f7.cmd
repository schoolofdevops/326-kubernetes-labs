kubectl apply -f labs/m12/work-pod-shell-start.yaml && kubectl wait --for=condition=Ready pod/shell-start -n instavote --timeout=2m && labs/m12/verify.sh broken
