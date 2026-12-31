kubectl create secret generic db-credentials -n instavote --from-literal=username=instavote --from-literal=password=lab-only-password
kubectl label secret db-credentials -n instavote app.kubernetes.io/name=db app.kubernetes.io/part-of=instavote app.kubernetes.io/component=database
