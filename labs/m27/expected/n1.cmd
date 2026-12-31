kubectl get configmap coredns -n kube-system -o jsonpath='{.data.Corefile}' > labs/m27/work-Corefile.orig
cp labs/m27/work-Corefile.orig labs/m27/work-Corefile
grep -n 'errors' labs/m27/work-Corefile
