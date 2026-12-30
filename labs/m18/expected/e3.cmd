kubectl patch job batch -n instavote -p '{"spec":{"suspend":false}}'
kubectl wait --for=condition=complete job/batch -n instavote --timeout=150s
kubectl get job batch -n instavote
