kubectl get deployment report -n instavote -o jsonpath='{.spec.template.spec.containers[0].resources.limits}{"\n"}'
