kubectl delete pod watch-poll watch-signal -n instavote --wait=true
kubectl delete configmap watcher-config watcher-script vote-config-v2 -n instavote
kubectl apply -f labs/m24/solution/configmap-vote.yaml -f labs/m24/solution/deployment-vote.yaml
kubectl rollout status deployment/vote -n instavote --timeout=3m | tail -n 1
