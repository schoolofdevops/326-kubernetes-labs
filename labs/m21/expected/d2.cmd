kubectl exec deploy/vote -n instavote -- sh -c 'printenv | grep ^REDIS_ | sort; echo; ls /etc/vote; cat /etc/vote/LOG_LEVEL; echo'
