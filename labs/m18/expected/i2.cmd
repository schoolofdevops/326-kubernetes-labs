kubectl wait --for=condition=failed job/fail-never job/fail-onfailure -n instavote --timeout=150s
kubectl get job fail-never fail-onfailure -n instavote
kubectl get pods -n instavote -l 'batch.kubernetes.io/job-name in (fail-never,fail-onfailure)'
