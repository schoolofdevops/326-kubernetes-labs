kubectl patch deployment vote -n instavote -p '{"spec":{"revisionHistoryLimit":2}}'
sleep 3
kubectl get rs -n instavote -l app.kubernetes.io/name=vote
