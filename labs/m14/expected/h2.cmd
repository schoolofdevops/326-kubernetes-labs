kubectl delete pod worker -n instavote --dry-run=server -v=6 2>&1 | grep -E '"Response"|dry run' | grep -v openapi
