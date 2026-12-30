curl -s http://127.0.0.1:8001/apis/apps/v1/namespaces/instavote/deployments/vote | jq '.metadata | {name, namespace, uid, generation, resourceVersion, creationTimestamp}'
