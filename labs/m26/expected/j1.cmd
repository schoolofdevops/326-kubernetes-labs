kubectl patch service vote-nodeport -n instavote --type merge -p '{"spec":{"ports":[{"port":80,"nodePort":8080}]}}'
