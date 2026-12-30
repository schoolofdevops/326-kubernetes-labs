kubectl apply -f labs/m21/optional/pod-subpath.yaml
kubectl wait --for=condition=Ready pod/subpath-demo -n instavote --timeout=90s
kubectl exec subpath-demo -n instavote -- sh -c 'echo "folder: $(cat /etc/motd/greeting)"; echo "subPath file: $(cat /etc/motd-one/greeting)"'
