kubectl proxy --port=8001 > labs/m14/work-proxy.log 2>&1 &
echo $! > labs/m14/work-proxy.pid
sleep 2
cat labs/m14/work-proxy.log; echo "proxy process id: $(cat labs/m14/work-proxy.pid)"
