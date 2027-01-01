kubectl get pods -n cnpg-system
kubectl logs -n cnpg-system deploy/cnpg-cloudnative-pg --tail=20 | jq -r 'select(.level == "error") | .msg + ": " + .error' | head -n 3
