kubectl wait --for=condition=Ready pod -l app.kubernetes.io/name=vote -n instavote --timeout=2m
