kubectl get deployment vote -n instavote -o jsonpath='{.metadata.annotations.runbook}{"\n"}'
