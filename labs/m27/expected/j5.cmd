kubectl delete pod dnsutils-broken -n instavote --now
kubectl apply -f labs/m27/work-pod-dnsutils-broken.yaml
kubectl wait --for=condition=Ready pod/dnsutils-broken -n instavote --timeout=120s
