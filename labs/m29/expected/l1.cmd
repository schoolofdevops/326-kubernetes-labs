kubectl create namespace instavote-two
kubectl create secret generic db-credentials -n instavote-two --from-literal=username=instavote --from-literal=password=lab-only-password
