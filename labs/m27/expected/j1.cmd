kubectl run dns-none -n instavote --dry-run=server --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --overrides='{"spec":{"dnsPolicy":"None"}}'
