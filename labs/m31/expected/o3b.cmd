for p in guaranteed burstable besteffort; do
  echo "$p: class $(kubectl get pod qos-$p -n instavote -o jsonpath='{.status.qosClass}'), oom_score_adj $(kubectl exec qos-$p -n instavote -- cat /proc/1/oom_score_adj)"
done
