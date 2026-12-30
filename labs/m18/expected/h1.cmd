kubectl apply -f labs/m18/optional/job-too-slow.yaml
kubectl wait --for=condition=failed job/too-slow -n instavote --timeout=90s
kubectl get job too-slow -n instavote
