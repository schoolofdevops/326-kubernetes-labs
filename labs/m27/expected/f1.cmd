kubectl delete pod dnsutils -n instavote --now
kubectl delete -f labs/m27/supplied/pods-dnspolicy.yaml
kubectl delete namespace instavote-staging
