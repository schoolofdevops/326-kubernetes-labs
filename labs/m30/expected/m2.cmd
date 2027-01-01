kubectl get cluster -n instavote -o custom-columns='NAME:.metadata.name,IMAGE:.spec.imageName,INSTANCES:.spec.instances,PHASE:.status.phase,PRIMARY:.status.currentPrimary'
