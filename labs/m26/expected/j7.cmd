for i in $(seq 1 10); do curl -sS -m 5 http://127.0.0.1:8080/version && break; sleep 2; done
