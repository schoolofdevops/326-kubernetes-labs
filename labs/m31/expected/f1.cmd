kubectl apply -f labs/m31/supplied/pod-cpu-demo.yaml
kubectl wait --for=condition=Ready pod/cpu-demo -n instavote --timeout=120s
