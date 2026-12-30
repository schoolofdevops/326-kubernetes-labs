kubectl logs -n instavote -l 'batch.kubernetes.io/job-name=tally-append,batch.kubernetes.io/job-completion-index=5' --prefix
