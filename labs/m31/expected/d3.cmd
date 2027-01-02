kubectl get pods -n instavote -o custom-columns='POD:.metadata.name,QOS:.status.qosClass,STOPPING:.metadata.deletionTimestamp'
