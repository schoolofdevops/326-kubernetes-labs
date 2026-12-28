kubectl wait --for=jsonpath='{.status.initContainerStatuses[0].state.running}' pod/worker -n instavote --timeout=3m
