kubectl patch pod worker --type=json -p '[{"op":"replace","path":"/spec/containers/0/command","value":["sh"]}]' 2>&1 | head -n 1
