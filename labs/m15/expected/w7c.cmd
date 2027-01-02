kubectl get endpointslices -n instavote -l kubernetes.io/service-name=vote -o jsonpath='{range .items[*].endpoints[*]}{.targetRef.name} ready={.conditions.ready}{"\n"}{end}'
kubectl get pods -n instavote -l 'app.kubernetes.io/name in (vote,vote-out)' -o custom-columns='NAME:.metadata.name,NAME_LABEL:.metadata.labels.app\.kubernetes\.io/name,OWNER:.metadata.ownerReferences[0].name'
