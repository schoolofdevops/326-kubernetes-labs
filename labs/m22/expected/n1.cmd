kubectl apply -f labs/m22/optional/pod-modes.yaml
kubectl wait --for=condition=Ready pod/modes-demo -n instavote --timeout=90s
kubectl exec modes-demo -n instavote -- ls -lL /etc/modes-secret
kubectl exec modes-demo -n instavote -- sh -c 'mount | grep modes-secret | cut -d" " -f1,3,5'
