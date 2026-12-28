kubectl label "$(kubectl get pods -n instavote -l app.kubernetes.io/name=vote -o name | head -n 1)" -n instavote app.kubernetes.io/name=vote-debug --overwrite
