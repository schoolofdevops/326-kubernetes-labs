kubectl get endpointslices -n instavote -l kubernetes.io/service-name=vote -o jsonpath='{range .items[0].endpoints[*]}{.addresses[0]}{"  ready="}{.conditions.ready}{"\n"}{end}'
