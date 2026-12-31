kubectl apply -f labs/m24/solution/pod-config-watcher.yaml
kubectl wait --for=condition=Ready pod/watch-poll -n instavote --timeout=90s
for round in 1 2 3; do
  start=$(date +%s)
  kubectl patch configmap watcher-config -n instavote -p "{\"data\":{\"MESSAGE\":\"round $round\"}}" > /dev/null
  for i in $(seq 1 300); do kubectl logs watch-poll -n instavote | tail -n 1 | grep -q "round $round" && break; sleep 1; done
  echo "round $round: the program saw the change after $(( $(date +%s) - start )) seconds"
done
