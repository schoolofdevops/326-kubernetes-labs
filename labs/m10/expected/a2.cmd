kubectl wait --for=condition=Available deployment/redis -n instavote --timeout=3m
