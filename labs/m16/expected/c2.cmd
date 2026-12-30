kubectl set image deployment/vote vote=localhost:5001/instavote/vote:v5 -n instavote
echo 'TOTAL  READY  UNAVAILABLE  UPDATED'
for i in $(seq 1 14); do kubectl get deployment vote -n instavote --no-headers -o custom-columns='TOTAL:.status.replicas,READY:.status.readyReplicas,UNAVAILABLE:.status.unavailableReplicas,UPDATED:.status.updatedReplicas'; sleep 1; done | uniq
