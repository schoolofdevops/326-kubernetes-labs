kubectl get configmap coredns -n kube-system -o jsonpath='{.data.Corefile}' > labs/m27/work-Corefile.orig
kubectl apply -f labs/m27/solution/pod-dnsutils.yaml
kubectl apply -f labs/m27/optional/corp-dns.yaml
kubectl rollout status deployment/corp-dns -n kube-system --timeout=3m
kubectl wait --for=condition=Ready pod/dnsutils -n instavote --timeout=120s
