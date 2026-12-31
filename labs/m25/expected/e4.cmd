for i in $(seq 1 12); do kubectl exec worker -c worker -n instavote -- wget -qO- -T 5 http://vote/version; echo; done | grep -o '"hostname":"[^"]*"' | sort | uniq -c
