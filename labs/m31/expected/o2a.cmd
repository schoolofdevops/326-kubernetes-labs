kubectl apply -f labs/m31/supplied/pod-pod-level.yaml
kubectl wait --for=condition=Ready pod/qos-pod-level -n instavote --timeout=120s
