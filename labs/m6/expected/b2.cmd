kubectl get nodes -o custom-columns='NODE:.metadata.name,ZONE:.metadata.labels.topology\.kubernetes\.io/zone,KUBELET:.status.nodeInfo.kubeletVersion,CPU:.status.capacity.cpu'
