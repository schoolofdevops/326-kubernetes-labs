kubectl get --raw /apis/storagemigration.k8s.io | jq -c '{name, versions: [.versions[].version], preferred: .preferredVersion.version}'
