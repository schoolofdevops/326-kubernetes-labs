kubectl apply -f labs/m23/optional/pod-token-demo.yaml
kubectl wait --for=condition=Ready pod/token-demo -n instavote --timeout=90s
kubectl exec token-demo -n instavote -- sh -c 'ls -lL /var/run/lab-token; echo "token file: $(wc -c < /var/run/lab-token/token) bytes"; mount | grep lab-token | cut -d" " -f1,3,5'
