POD=$(kubectl get pods -n instavote -l app.kubernetes.io/name=vote -o name | head -1); echo "$POD"
