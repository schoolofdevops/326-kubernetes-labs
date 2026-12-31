kubectl exec projected-demo -n instavote -- sh -c 'ls /etc/merged; echo; ls /etc/merged/podinfo; echo; stat -L -c "%a %n" /etc/merged/LOG_LEVEL /etc/merged/password'
