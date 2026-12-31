for name in db db.instavote db.instavote.svc db.instavote.svc.cluster.local; do
  echo "$name -> $(kubectl exec -n instavote dnsutils -- dig +search +short $name)"
done
