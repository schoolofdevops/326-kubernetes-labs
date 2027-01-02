kubectl apply -f labs/m31/supplied/pod-mem-demo.yaml
kubectl wait --for=jsonpath='{.status.containerStatuses[0].state.terminated.reason}'=OOMKilled pod/mem-demo -n instavote --timeout=120s
