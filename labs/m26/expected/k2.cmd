kubectl run lookup -n instavote --rm -i -q --restart=Never --image=busybox:1.37.0 -- nslookup db-alias.instavote.svc.cluster.local
