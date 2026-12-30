kubectl get --raw /openapi/v3 | jq -r '.paths | keys[]' | grep -E '^(api/v1|apis/apps/v1)$'
