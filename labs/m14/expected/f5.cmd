kubectl get --raw "$(cat labs/m14/work-path.txt)" | jq -r .metadata.name
