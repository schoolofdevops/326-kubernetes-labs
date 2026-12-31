kubectl get services -n instavote -o custom-columns='NAME:.metadata.name,TYPE:.spec.type,PORT:.spec.ports[0].port,NODEPORT:.spec.ports[0].nodePort,EXTERNAL-IP:.status.loadBalancer.ingress[0].ip'
