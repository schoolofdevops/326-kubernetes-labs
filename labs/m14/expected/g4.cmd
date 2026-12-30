kubectl scale deployment vote -n instavote --replicas=4 && kubectl rollout status deployment/vote -n instavote
