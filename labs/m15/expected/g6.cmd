kubectl apply -f labs/m15/work-vote-guard.yaml
kubectl wait --for=jsonpath='{.status.readyReplicas}'=2 replicaset/vote-guard -n instavote --timeout=120s
kubectl get pods -n instavote -o custom-columns='NAME:.metadata.name,OWNER:.metadata.ownerReferences[0].name'
