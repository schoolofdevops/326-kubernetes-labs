kubectl get pods -n instavote -l 'app.kubernetes.io/name in (vote,worker)' --field-selector metadata.name=worker
