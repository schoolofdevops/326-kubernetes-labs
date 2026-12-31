for i in $(seq 1 60); do [ "$(kubectl get endpointslices -n instavote -l app.kubernetes.io/name=named-demo -o name | wc -l)" -eq 1 ] && break; sleep 1; done
kubectl get endpointslices -n instavote -l app.kubernetes.io/name=named-demo
for s in named-demo number-demo; do
  for i in $(seq 1 10); do out=$(kubectl exec worker -c worker -n instavote -- wget -qO- -T 5 http://$s/ 2>&1) && break; sleep 1; done
  echo "$s: $(echo "$out" | head -n 1)"
done
