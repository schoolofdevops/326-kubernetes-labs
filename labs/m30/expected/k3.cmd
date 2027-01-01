kubectl apply -f labs/m30/supplied/cluster-no-instances.yaml --dry-run=server -o jsonpath='{.spec.instances}{"\n"}'
