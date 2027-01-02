kubectl get node k8s-lab-worker3 -o jsonpath='{range .status.conditions[?(@.type=="MemoryPressure")]}{.type} {.status}{"\n"}{end}{.spec.taints}{"\n"}'
