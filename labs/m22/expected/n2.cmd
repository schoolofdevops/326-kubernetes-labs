kubectl patch secret modes-secret -n instavote -p '{"stringData":{"password":"lab-only-password-v2"}}'
for i in $(seq 1 60); do [ "$(kubectl exec modes-demo -n instavote -- cat /etc/modes-secret/password)" = lab-only-password-v2 ] && break; sleep 5; done
kubectl exec modes-demo -n instavote -- sh -c 'echo "file: $(cat /etc/modes-secret/password)"; echo "variable: $DB_PASSWORD"'
