kubectl apply -f labs/m27/starter/service-db-staging.yaml
kubectl get services -A --field-selector metadata.name=db
