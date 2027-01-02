kubectl get --raw /api/v1/nodes/k8s-lab-worker/proxy/configz | jq '.kubeletconfig | {evictionHard, evictionSoft, evictionPressureTransitionPeriod, failSwapOn, memorySwap}'
