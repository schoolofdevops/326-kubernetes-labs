kubectl exec worker -c worker -- wget -qO- -T 5 http://vote/version
