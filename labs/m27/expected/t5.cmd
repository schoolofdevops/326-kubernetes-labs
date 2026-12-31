kubectl get configmap coredns -n kube-system -o json | jq --rawfile c labs/m27/work-Corefile.orig '.data.Corefile = $c' | kubectl replace -f -
kubectl rollout restart deployment/coredns -n kube-system
kubectl delete -f labs/m27/optional/corp-dns.yaml
kubectl delete pod dnsutils -n instavote --now
kubectl rollout status deployment/coredns -n kube-system --timeout=3m
bash labs/m27/check.sh corefile-default
