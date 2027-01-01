kubectl get statefulset pgdb-postgres -n instavote -o jsonpath='{.spec.template.spec.containers[0].resources}{"\n"}'
kubectl get pods -n instavote -l app.kubernetes.io/instance=pgdb
