kubectl patch deployment vote -n instavote -p '{"spec":{"strategy":{"rollingUpdate":{"maxSurge":0,"maxUnavailable":1}}}}'
kubectl rollout history deployment/vote -n instavote
