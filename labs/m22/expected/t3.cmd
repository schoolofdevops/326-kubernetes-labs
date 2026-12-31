kubectl get secret demo-tls -n instavote -o jsonpath='{.data.tls\.crt}' | base64 -d | openssl x509 -noout -subject -enddate
