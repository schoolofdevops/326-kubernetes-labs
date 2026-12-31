kubectl patch configmap watcher-config -n instavote -p '{"data":{"MESSAGE":"closed for the night"}}'
for i in $(seq 1 60); do kubectl exec watch-poll -n instavote -- cat /etc/watch/MESSAGE | grep -q closed && break; sleep 5; done
sleep 4
for p in watch-poll watch-signal; do echo "== $p"; kubectl logs $p -n instavote; done
