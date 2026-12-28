kubectl get pods -n instavote -l 'app.kubernetes.io/name in (vote,worker)' --field-selector status.phase=Running
