kubectl get endpoints probe-demo -n instavote
for i in $(seq 1 12); do kubectl exec worker -c worker -n instavote -- wget -qO- -T 5 http://probe-demo/ || echo failed; done | sort | uniq -c
