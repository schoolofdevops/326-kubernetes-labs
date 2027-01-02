kubectl apply -f labs/m31/supplied/deployment-db.yaml -f labs/m31/supplied/deployment-redis.yaml -f labs/m31/supplied/deployment-result.yaml
for d in db redis result; do kubectl rollout status deployment/$d -n instavote --timeout=180s; done
