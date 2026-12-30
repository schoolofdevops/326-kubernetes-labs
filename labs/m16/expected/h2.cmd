kubectl patch deployment vote -n instavote -p '{"metadata":{"annotations":{"kubernetes.io/change-cause":"back to v3 because v4 is slow at checkout"}},"spec":{"template":{"spec":{"containers":[{"name":"vote","image":"localhost:5001/instavote/vote:v3"}]}}}}'
kubectl rollout status deployment/vote -n instavote | tail -n 1
kubectl rollout history deployment/vote -n instavote
