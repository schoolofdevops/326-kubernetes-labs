for i in 1 2 3 4 5 6 7; do kubectl get pod conditions-demo -n instavote -o jsonpath='{.status.phase}{"  "}{range .status.conditions[*]}{.type}{"="}{.status}{" "}{end}{"\n"}'; sleep 3; done
