kubectl apply -f labs/m21/optional/pod-prefix.yaml
kubectl wait --for=condition=Ready pod/prefix-demo -n instavote --timeout=90s
kubectl exec prefix-demo -n instavote -- printenv | grep ^APP_ | sort
