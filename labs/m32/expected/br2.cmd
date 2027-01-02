kubectl get pods -n instavote -l app=report -o custom-columns='POD:.metadata.name,PHASE:.status.phase,REASON:.status.reason'
