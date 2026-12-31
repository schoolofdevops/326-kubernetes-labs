kubectl exec deploy/db -n instavote -- sh -c 'echo "user: $POSTGRES_USER"; echo "password is set: ${POSTGRES_PASSWORD:+yes}"'
