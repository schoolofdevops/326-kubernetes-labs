kubectl get --raw /api/v1 | jq -r '.resources[] | select(.name == "pods" or .name == "pods/log" or .name == "nodes" or .name == "namespaces") | [.name, .namespaced, (.verbs | join(","))] | @tsv'
