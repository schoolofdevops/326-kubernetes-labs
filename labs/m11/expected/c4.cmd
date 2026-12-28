kubectl exec worker -c worker -n instavote -- wget -qO- -T 2 http://vote/version
