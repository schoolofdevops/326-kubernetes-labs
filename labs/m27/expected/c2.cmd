kubectl exec -n instavote dnsutils -- dig +short -x "$POD_IP"
