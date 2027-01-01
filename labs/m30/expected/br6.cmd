helm upgrade cnpg cnpg/cloudnative-pg --version 0.30.0 -n cnpg-system --wait --hide-notes
kubectl api-resources --api-group=postgresql.cnpg.io --no-headers | wc -l
