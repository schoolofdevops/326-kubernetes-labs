kubectl exec worker -c log-viewer -- sh -c 'until [ -f /shared/worker.exit ]; do sleep 2; done; cat /shared/worker.log'
