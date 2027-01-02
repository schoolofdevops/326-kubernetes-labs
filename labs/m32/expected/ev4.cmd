kubectl apply -f labs/m32/supplied/pods-eviction.yaml
for i in $(seq 1 60); do [ "$(kubectl get pods -n instavote -l lab.module=m32 --field-selector=status.phase=Failed -o name | wc -l)" -ge 3 ] && break; sleep 5; done
kubectl get pods -n instavote -l lab.module=m32 -o custom-columns='POD:.metadata.name,PHASE:.status.phase,REASON:.status.reason'
