kubectl exec worker -c log-viewer -- nc -w 2 localhost 8081; echo "exit code: $?"
