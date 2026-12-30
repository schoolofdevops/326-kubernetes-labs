kubectl get daemonset kube-proxy -n kube-system -o jsonpath='{.spec.template.spec.tolerations}{"\n"}'
