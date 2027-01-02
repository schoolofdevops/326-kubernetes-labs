kubectl get --raw /apis/apps/v1 | jq -r '.resources[] | select(.name == "deployments") | .storageVersionHash'
