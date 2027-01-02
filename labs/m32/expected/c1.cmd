kubectl apply -f labs/m32/starter/pod-mem-hungry.yaml
kubectl wait --for=jsonpath='{.status.containerStatuses[0].state.terminated.reason}'=OOMKilled pod/mem-hungry -n instavote --timeout=180s
