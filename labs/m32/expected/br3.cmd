kubectl get pods -n instavote -l app=report -o json | jq -r '[.items[] | select(.status.reason == "Evicted")][0].status.message'
