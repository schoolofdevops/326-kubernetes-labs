kubectl exec -n instavote dnsutils -- dig +noall +comments intranet.corp.lab | grep -o 'status: [A-Z]*'
CORP_DNS=$(kubectl get service corp-dns -n kube-system -o jsonpath='{.spec.clusterIP}')
echo "address of corp-dns: $CORP_DNS"
