kubectl apply -f labs/m27/supplied/pods-dnspolicy.yaml
kubectl wait --for=jsonpath='{.status.phase}'=Succeeded pod -l app.kubernetes.io/component=dns-demo -n instavote --timeout=180s
