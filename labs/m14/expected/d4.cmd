kubectl get --raw "$(labs/m14/starter/api-path.sh deployments.apps vote)" | jq -r ".kind, .metadata.name"
