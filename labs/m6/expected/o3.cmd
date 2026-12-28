kubectl get deployment vote -o yaml | sed -n '/^  template:/,/^status:/{/^status:/!p}'
