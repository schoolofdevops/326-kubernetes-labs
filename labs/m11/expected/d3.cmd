kubectl wait --for=jsonpath='{.status.containerStatuses[0].restartCount}'=1 $POD -n instavote --timeout=3m
