kubectl exec worker -c worker -n instavote -- sh -c 'until [ -f /shared/worker.exit ]; do sleep 1; done; cat /shared/worker.log'
