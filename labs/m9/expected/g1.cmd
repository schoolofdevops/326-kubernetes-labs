kubectl get pods -n instavote -l 'app.kubernetes.io/name in (vote,worker)' -L app.kubernetes.io/name
