kubectl wait --for=jsonpath='{.status.readyInstances}'=2 cluster/votes-db -n instavote --timeout=300s
