kubectl patch deployment vote -n instavote -p '{"metadata":{"annotations":{"kubernetes.io/change-cause":"release v4 with the new vote page"}},"spec":{"template":{"spec":{"containers":[{"name":"vote","image":"localhost:5001/instavote/vote:v4"}]}}}}'
kubectl rollout status deployment/vote -n instavote | tail -n 1
kubectl rollout history deployment/vote -n instavote
