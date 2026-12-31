for name in db db.instavote db.instavote-staging; do
  echo "$name -> $(kubectl exec -n instavote dnsutils -- dig +search +short $name)"
done
