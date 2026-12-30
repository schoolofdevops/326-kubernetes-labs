kubectl get --raw /openapi/v3/apis/apps/v1 | jq -r '.components.schemas["io.k8s.api.apps.v1.Deployment"].properties | keys[]'
