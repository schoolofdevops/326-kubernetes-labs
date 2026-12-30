kubectl patch configmap motd -n instavote -p '{"data":{"greeting":"goodbye"}}'
for i in $(seq 1 60); do [ "$(kubectl exec subpath-demo -n instavote -- cat /etc/motd/greeting)" = goodbye ] && break; sleep 5; done
kubectl exec subpath-demo -n instavote -- sh -c 'echo "folder: $(cat /etc/motd/greeting)"; echo "subPath file: $(cat /etc/motd-one/greeting)"'
