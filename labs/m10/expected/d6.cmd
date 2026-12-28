kubectl exec deploy/redis -n instavote -- redis-cli rpush votes '{"voter_id":"lab-1","choice":"cats"}'
