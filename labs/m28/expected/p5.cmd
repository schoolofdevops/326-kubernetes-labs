bash -c '. labs/tools/lib.sh; cast_and_count http://127.0.0.1:8080 http://127.0.0.1:8443'
kubectl rollout undo deployment/result -n instavote
kubectl rollout status deployment/result -n instavote --timeout=120s
