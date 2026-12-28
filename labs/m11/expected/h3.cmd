kubectl get deployment vote -n instavote -o jsonpath='{.spec.template.spec.containers[0].livenessProbe}{"\n"}'
