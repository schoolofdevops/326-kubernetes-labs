kubectl apply -f labs/m27/starter/pod-dnsutils.yaml
kubectl wait --for=condition=Ready pod/dnsutils -n instavote --timeout=120s
