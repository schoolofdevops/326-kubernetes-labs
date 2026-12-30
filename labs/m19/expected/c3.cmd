kubectl logs -n instavote -l batch.kubernetes.io/job-name=tally --prefix | grep -E 'partition (3|5)'
