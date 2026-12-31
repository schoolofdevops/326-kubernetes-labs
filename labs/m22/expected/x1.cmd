labs/m22/registry.sh stop 2>/dev/null
docker ps --filter name=m22- --format '{{.Names}}'
