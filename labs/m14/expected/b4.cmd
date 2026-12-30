curl -s http://127.0.0.1:8001/apis/apps/v1 | jq -c '.resources[] | select(.name == "deployments") | {name, namespaced, verbs}'
