NODE=$(kubectl get nodes -o name | grep worker | head -n 1)
kubectl get --raw "/api/v1/nodes/${NODE#node/}/proxy/configz" | jq -c '.kubeletconfig | {syncFrequency, configMapAndSecretChangeDetectionStrategy}'
