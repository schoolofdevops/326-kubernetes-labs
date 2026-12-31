kubectl exec -n instavote dnsutils-broken -- dig +search +time=2 +tries=1 db; echo "dig exit code: $?"
