kubectl debug node/k8s-lab-worker -n instavote --image=busybox:1.37.0 -c nodedbg -- sh -c 'cat /host/etc/hostname; head -n 3 /host/var/lib/kubelet/config.yaml'
