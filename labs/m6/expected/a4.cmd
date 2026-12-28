kubectl get deployment vote -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
