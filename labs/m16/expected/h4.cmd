kubectl patch deployment vote -n instavote --type=json -p '[{"op":"remove","path":"/spec/revisionHistoryLimit"}]'
kubectl annotate deployment vote -n instavote kubernetes.io/change-cause-
kubectl apply -f labs/app/checkpoints/m17/deployment-vote.yaml
