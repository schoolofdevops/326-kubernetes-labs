for p in clusterfirst default hostnet-clusterfirst hostnet-withhostnet none; do echo "--- dnspolicy-$p"; kubectl logs dnspolicy-$p -n instavote; done
