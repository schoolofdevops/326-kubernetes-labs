kubectl exec worker -c worker -n instavote -- wget -qO- -T 10 http://vote/ready
