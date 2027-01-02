kubectl apply -f labs/m32/supplied/pod-mem-steady.yaml
kubectl wait --for=condition=Ready pod/mem-steady -n instavote --timeout=120s
