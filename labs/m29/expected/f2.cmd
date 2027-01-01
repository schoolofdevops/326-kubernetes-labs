until kubectl get pods -n instavote -l app.kubernetes.io/instance=pgdb | grep -q ImagePull; do sleep 2; done
kubectl get pods -n instavote -l app.kubernetes.io/instance=pgdb
