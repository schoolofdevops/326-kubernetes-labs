kubectl apply -f labs/m18/optional/job-fail-never.yaml -f labs/m18/optional/job-fail-onfailure.yaml
sleep 16
kubectl get pods -n instavote -l 'batch.kubernetes.io/job-name in (fail-never,fail-onfailure)'
