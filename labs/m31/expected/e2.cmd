kubectl create deployment filler -n instavote --image=registry.k8s.io/pause:3.10 --replicas=0
kubectl set resources deployment/filler -n instavote --requests=cpu=1500m
