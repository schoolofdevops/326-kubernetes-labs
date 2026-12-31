tail -6 labs/m27/work-Corefile | sed 's/forward \. [0-9.]*/forward . <address of corp-dns>/'
kubectl get configmap coredns -n kube-system -o json | jq --rawfile c labs/m27/work-Corefile '.data.Corefile = $c' | kubectl replace -f -
kubectl rollout restart deployment/coredns -n kube-system
kubectl rollout status deployment/coredns -n kube-system --timeout=3m
