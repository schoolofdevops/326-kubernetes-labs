kubectl patch daemonset node-agent -n instavote -p '{"spec":{"updateStrategy":{"type":"OnDelete","rollingUpdate":null}}}'
kubectl set image daemonset/node-agent agent=busybox:1.36.1 -n instavote
sleep 8
kubectl get daemonset node-agent -n instavote
