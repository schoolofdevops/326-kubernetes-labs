for i in $(seq 1 10); do a=$(kubectl exec -n instavote dnsutils -- dig +short intranet.corp.lab); [ -n "$a" ] && break; sleep 2; done
echo "intranet.corp.lab -> $a"
echo "kubernetes.default -> $(kubectl exec -n instavote dnsutils -- dig +search +short kubernetes.default)"
