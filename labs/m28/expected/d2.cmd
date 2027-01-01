for port in 8080 8443; do
  for i in $(seq 1 10); do curl -fsS -m 3 127.0.0.1:$port/version && break; sleep 2; done
  echo
done
