kubectl apply -f labs/m24/starter/pod-config-watcher.yaml
kubectl wait --for=condition=Ready pod/watch-poll pod/watch-signal -n instavote --timeout=90s
