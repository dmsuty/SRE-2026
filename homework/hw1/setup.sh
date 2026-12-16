#!/bin/bash
set -e
cd "$(dirname "$0")"

minikube start -p minikube --driver=docker
k() { kubectl --context minikube -n sre-hw1 "$@"; }

for v in v1 v2; do
  docker build --build-arg VERSION="$v" -t "sre-hello:$v" app
  minikube -p minikube image load "sre-hello:$v"
done

k create namespace sre-hw1 --dry-run=client -o yaml | k apply -f -
k apply -f kubernetes/app.yaml
k run load --image=sre-hello:v1 --image-pull-policy=Never --dry-run=client -o yaml \
  --command -- sleep infinity | k apply -f -

k rollout status deployment/hello
k wait --for=condition=Ready pod/load
k get pods
