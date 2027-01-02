kubectl get --raw /apis/apps | jq -c '{name, versions: [.versions[].version]}'
