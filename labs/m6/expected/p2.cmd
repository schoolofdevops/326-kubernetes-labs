kubectl get pods -l 'app in (vote,result)' --field-selector status.phase=Running
