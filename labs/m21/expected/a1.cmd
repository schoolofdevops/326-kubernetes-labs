kubectl get deployment vote -n instavote -o jsonpath='{range .spec.template.spec.containers[0].env[*]}{.name}={.value}{"\n"}{end}'
kubectl get pod worker -n instavote -o jsonpath='{range .spec.containers[?(@.name=="worker")].env[*]}{.name}={.value}{"\n"}{end}'
