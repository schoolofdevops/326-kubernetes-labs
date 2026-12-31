kubectl get deployment db -n instavote -o jsonpath='{range .spec.template.spec.containers[0].env[*]}{.name}: {.valueFrom.secretKeyRef.name}/{.valueFrom.secretKeyRef.key}{"\n"}{end}'
kubectl get pod worker -n instavote -o jsonpath='{range .spec.containers[?(@.name=="worker")].env[*]}{.name}: {.valueFrom.secretKeyRef.name}/{.valueFrom.secretKeyRef.key}{"\n"}{end}'
