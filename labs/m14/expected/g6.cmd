kubectl scale deployment vote -n instavote --replicas=3 && kubectl label deployment vote -n instavote lab- && kubectl rollout status deployment/vote -n instavote
