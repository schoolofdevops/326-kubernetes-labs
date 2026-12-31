kubectl get pods -n reloader
kubectl get clusterrole reloader-reloader-role -o json | jq -c '.rules[] | select(.resources | index("configmaps")) | {resources, verbs}'
