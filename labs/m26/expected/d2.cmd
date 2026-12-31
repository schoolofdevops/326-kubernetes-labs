kubectl get endpointslices -n instavote -l 'kubernetes.io/service-name in (vote,vote-nodeport,vote-lb)'
