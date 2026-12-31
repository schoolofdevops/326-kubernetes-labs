kubectl exec -n instavote dnsutils -- dig +noall +comments nope.instavote.svc.cluster.local | grep -o 'status: [A-Z]*'
