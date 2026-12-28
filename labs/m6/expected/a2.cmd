kubectl get deployment vote -o yaml | sed -n '/^spec:/,/^status:/{/^status:/!p}'
