kubectl get pod worker -o jsonpath='{.status.phase}{"  "}{range .status.conditions[*]}{.type}={.status} {end}{"\n"}'
