kubectl apply -f labs/m13/starter/pod-vote-image.yaml && kubectl wait --for=jsonpath='{.status.containerStatuses[0].state.waiting.reason}'=ImagePullBackOff pod/debug-image -n instavote --timeout=150s
