kubectl patch deployment vote -n instavote -p '{"spec":{"strategy":{"type":"Recreate","rollingUpdate":null}}}'
kubectl set image deployment/vote vote=localhost:5001/instavote/vote:v5 -n instavote
kubectl exec worker -c worker -n instavote -- sh -c 'for i in $(seq 1 60); do wget -qO- -T 2 http://vote/version 2>/dev/null || echo FAILED; sleep 0.5; done' | grep -oE '"version":"[^"]*"|FAILED' | sort | uniq -c
