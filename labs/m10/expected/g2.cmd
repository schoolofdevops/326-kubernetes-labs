kubectl wait --for=condition=Ready pod/order-sidecar pod/order-regular -n instavote --timeout=2m
