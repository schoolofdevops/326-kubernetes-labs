for d in db redis result worker; do
  kubectl patch deployment $d -n instavote --patch-file labs/m28/optional/patch-readiness-$d.yaml
  kubectl rollout status deployment/$d -n instavote --timeout=180s
done
