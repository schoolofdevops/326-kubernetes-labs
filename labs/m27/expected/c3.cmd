kubectl get configmap worker-config -n instavote -o jsonpath='{.data.POSTGRES_HOST}{" "}{.data.REDIS_HOST}{"\n"}'
