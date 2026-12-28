kubectl wait pod/worker --for=jsonpath='{.status.containerStatuses[0].lastState.terminated.exitCode}'=1 --timeout=90s
