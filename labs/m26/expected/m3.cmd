kubectl logs deploy/probe-src -n instavote | grep 'url:' | tail -3 | grep -o '::ffff:[0-9.]*' | sort | uniq -c
