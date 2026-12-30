kubectl delete replicaset vote-guard -n instavote
kubectl wait --for=delete pod -n instavote -l app.kubernetes.io/name=vote-guard --timeout=120s
rm -f labs/m15/work-vote-guard.yaml
kubectl get pod worker -n instavote
