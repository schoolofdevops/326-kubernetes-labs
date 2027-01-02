kubectl apply -f labs/m31/supplied/pod-guaranteed.yaml -f labs/m31/supplied/pod-burstable.yaml -f labs/m31/supplied/pod-besteffort.yaml
kubectl wait --for=condition=Ready pod/qos-guaranteed pod/qos-burstable pod/qos-besteffort -n instavote --timeout=120s
