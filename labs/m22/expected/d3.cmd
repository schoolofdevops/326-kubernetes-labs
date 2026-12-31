kubectl create secret docker-registry registry-login -n instavote --docker-server=localhost:5002 --docker-username=lab-user --docker-password=lab-only-registry-password
kubectl label secret registry-login -n instavote app.kubernetes.io/name=vote-private app.kubernetes.io/part-of=instavote
