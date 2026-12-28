kubectl exec worker -c worker -- sh -c 'until [ -f /shared/worker.exit ]; do sleep 2; done; nc -w 3 localhost 8080'
