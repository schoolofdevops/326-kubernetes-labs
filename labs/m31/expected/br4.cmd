kubectl get deployment vote -n instavote -o jsonpath='{.spec.template.spec.containers[0].resources.requests.cpu}{"\n"}'
kubectl get nodes -o custom-columns='NODE:.metadata.name,CPU:.status.allocatable.cpu'
