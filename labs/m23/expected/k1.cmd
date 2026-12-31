kubectl apply -f labs/m23/optional/pod-clash.yaml
kubectl wait --for=condition=Ready pod/clash-demo -n instavote --timeout=90s
kubectl exec clash-demo -n instavote -- sh -c 'ls /etc/both; echo "username: $(cat /etc/both/username)"'
