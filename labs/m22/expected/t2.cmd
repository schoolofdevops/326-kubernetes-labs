kubectl create secret tls demo-tls -n instavote --cert=labs/m22/.work/tls/tls.crt --key=labs/m22/.work/tls/tls.key
kubectl get secret demo-tls -n instavote
kubectl describe secret demo-tls -n instavote
