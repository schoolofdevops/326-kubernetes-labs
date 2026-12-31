kubectl exec deploy/vote -n instavote -- sh -c 'echo "lines that mention /etc/vote: $(grep -c /etc/vote /app/app.py)"; grep -n "signal.signal" /app/app.py'
