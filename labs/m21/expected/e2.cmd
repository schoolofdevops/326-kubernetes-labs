kubectl replace --force -f labs/m21/supplied/pod-worker.yaml
kubectl wait --for=condition=Ready pod/worker -n instavote --timeout=3m
