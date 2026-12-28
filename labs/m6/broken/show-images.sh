#!/usr/bin/env bash
# Prints the image the web front end runs. The path in the JSONPath expression is wrong; find the right one with
# kubectl get deployment vote -o yaml.
kubectl get deployment vote -o jsonpath='{.spec.containers[0].image}{"\n"}'
