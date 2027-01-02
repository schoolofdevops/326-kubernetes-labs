kubectl apply -f labs/m32/supplied/pod-cpu-free.yaml
kubectl wait --for=condition=Ready pod/cpu-free -n instavote --timeout=120s
