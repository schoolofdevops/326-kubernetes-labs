kubectl apply -f labs/m23/solution/deployment-vote-banner.yaml
kubectl rollout status deployment/vote-banner -n instavote --timeout=3m | tail -n 1
kubectl exec deploy/vote-banner -n instavote -- sh -c 'echo "subPath file: $(cat /app/banner.txt)"; echo "folder file:  $(cat /etc/banner/banner.txt)"'
