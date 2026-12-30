kubectl apply -f labs/m13/starter/pod-vote-restarts.yaml && kubectl wait --for=jsonpath='{.status.containerStatuses[0].restartCount}'=1 pod/debug-restarts -n instavote --timeout=120s
