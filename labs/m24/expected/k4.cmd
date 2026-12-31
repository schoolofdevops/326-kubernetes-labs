kubectl patch configmap vote-config -n instavote -p '{"data":{"LOG_LEVEL":"WARNING"}}'
for i in $(seq 1 24); do [ "$(kubectl get deployment vote-auto -n instavote -o json | jq '.spec.template.spec.containers[0].env // [] | length')" -gt 0 ] && break; sleep 5; done
kubectl rollout status deployment/vote-auto -n instavote --timeout=3m | tail -n 1
kubectl get deployment vote-auto -n instavote -o json | jq -c '.spec.template.spec.containers[0].env[0] | {name, hash_length: (.value | length)}'
kubectl logs -n reloader deploy/reloader-reloader --tail=1 | sed 's/^time="[^"]*" //'
