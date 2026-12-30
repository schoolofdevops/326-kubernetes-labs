kubectl debug debug-restarts -n instavote --image=busybox:1.37.0 -c debugger -- sh -c 'wget -qS -O /dev/null http://localhost:8080/healthz 2>&1 | head -n 2; wget -qO- http://localhost:8080/health'
