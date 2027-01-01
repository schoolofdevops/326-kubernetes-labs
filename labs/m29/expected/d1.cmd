kubectl apply -f labs/m29/supplied/pod-psql-client.yaml
kubectl wait --for=condition=Ready pod/psql-client -n instavote --timeout=120s
