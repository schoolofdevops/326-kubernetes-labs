kubectl exec worker -c worker -n instavote -- wget -qO- -T 5 http://vote/version
