kubectl wait --for=delete pod/vote-bare -n instavote --timeout=60s
kubectl get replicaset vote-demo -n instavote
kubectl get events -n instavote --field-selector involvedObject.name=vote-demo,reason=SuccessfulDelete | grep -E 'LAST SEEN|vote-bare'
