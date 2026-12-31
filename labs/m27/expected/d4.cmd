kubectl run stg-probe -n instavote-staging --restart=Never --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --command -- sh -c 'for name in db db.instavote db.instavote-staging; do echo "$name -> $(dig +search +short $name)"; done'
kubectl wait --for=jsonpath='{.status.phase}'=Succeeded pod/stg-probe -n instavote-staging --timeout=120s
kubectl logs stg-probe -n instavote-staging
