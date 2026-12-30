curl -s http://127.0.0.1:8001/apis | jq -r '.groups[] | "\(.name) \(.preferredVersion.groupVersion)"' | head -n 5
