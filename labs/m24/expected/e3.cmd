kubectl exec watch-signal -n instavote -- kill -HUP 1
sleep 3
kubectl logs watch-signal -n instavote
kubectl get pods watch-poll watch-signal -n instavote -o custom-columns='NAME:.metadata.name,RESTARTS:.status.containerStatuses[0].restartCount'
