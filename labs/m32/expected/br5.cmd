kubectl set resources deployment/report -n instavote --requests=ephemeral-storage=128Mi --limits=ephemeral-storage=256Mi
kubectl delete pods -n instavote -l app=report --field-selector=status.phase=Failed
kubectl rollout status deployment/report -n instavote --timeout=180s
