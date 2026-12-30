kubectl apply -f labs/m17/starter/daemonset-node-agent.yaml
echo 'READY  MOST-PODS-ON-ONE-NODE'
for i in $(seq 1 20); do kubectl get pods -n instavote -l app.kubernetes.io/name=node-agent -o json | jq -r '[.items[] | select(.metadata.deletionTimestamp == null)] | "\(map(select(.status.containerStatuses[0].ready == true)) | length)      \(group_by(.spec.nodeName) | map(length) | max)"'; sleep 0.5; done | uniq
