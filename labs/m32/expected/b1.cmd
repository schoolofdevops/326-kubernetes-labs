kubectl apply -f labs/m32/starter/pod-cpu-hungry.yaml
kubectl wait --for=condition=Ready pod/cpu-hungry -n instavote --timeout=120s
