kubectl exec worker -c worker -n instavote -- sh -c 'for i in 1 2 3 4 5; do wget -qO- -T 5 http://vote/version && exit 0; sleep 2; done; exit 1'
