kubectl get crd clusters.postgresql.cnpg.io -o jsonpath='{.spec.versions[0].additionalPrinterColumns[*].name}{"\n"}'
