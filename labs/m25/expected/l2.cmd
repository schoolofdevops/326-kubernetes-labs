for s in named-demo number-demo; do
  for i in $(seq 1 30); do out=$(kubectl exec worker -c worker -n instavote -- wget -qO- -T 5 http://$s/ 2>/dev/null) && break; sleep 1; done
  echo "$s: $out"
done
