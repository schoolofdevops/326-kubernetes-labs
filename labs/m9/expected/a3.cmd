kubectl patch deployment vote --type=json -p '[{"op":"replace","path":"/spec/selector/matchLabels","value":{"app.kubernetes.io/name":"vote"}}]'
