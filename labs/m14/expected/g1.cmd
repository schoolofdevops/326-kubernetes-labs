echo 'generation resourceVersion observedGeneration'; kubectl get deployment vote -n instavote -o jsonpath='{.metadata.generation} {.metadata.resourceVersion} {.status.observedGeneration}{"\n"}'
