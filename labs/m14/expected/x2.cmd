kubectl get --raw /openapi/v3 | jq -r '.paths["apis/apps/v1"].serverRelativeURL'
