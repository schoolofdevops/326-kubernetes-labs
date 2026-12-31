kubectl get deployment db -n instavote -o jsonpath='{range .spec.template.spec.containers[0].env[*]}{.name}={.value}{"\n"}{end}'
kubectl get pod worker -n instavote -o jsonpath='{range .spec.containers[?(@.name=="worker")].env[*]}{.name}={.value}{"\n"}{end}'
kubectl get configmap db-config -n instavote -o jsonpath='{.data}'
