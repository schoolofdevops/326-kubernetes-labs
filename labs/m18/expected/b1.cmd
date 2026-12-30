kubectl apply -f labs/m18/starter/job-batch.yaml
echo 'ACTIVE  SUCCEEDED'
for i in $(seq 1 20); do kubectl get job batch -n instavote -o json | jq -r '"\(.status.active // 0)       \(.status.succeeded // 0)"'; sleep 2; done | uniq
