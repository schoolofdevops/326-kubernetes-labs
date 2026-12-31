kubectl patch configmap banner -n instavote -p '{"data":{"banner.txt":"Voting is closed"}}'
for i in $(seq 1 60); do [ "$(kubectl exec deploy/vote-banner -n instavote -- cat /etc/banner/banner.txt)" = "Voting is closed" ] && break; sleep 5; done
kubectl exec deploy/vote-banner -n instavote -- sh -c 'echo "subPath file: $(cat /app/banner.txt)"; echo "folder file:  $(cat /etc/banner/banner.txt)"'
