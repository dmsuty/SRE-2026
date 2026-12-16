#!/bin/bash
set -e
cd "$(dirname "$0")"

k() { kubectl --context minikube -n sre-hw1 "$@"; }

minikube -p minikube status >/dev/null || minikube start -p minikube --driver=docker
if ! k get namespace sre-hw1 >/dev/null 2>&1; then
  k create namespace sre-hw1
fi

images=$(minikube -p minikube image ls)
for v in v1 v2; do
  if ! grep -q "sre-hello:$v$" <<< "$images"; then
    docker build --build-arg VERSION="$v" -t "sre-hello:$v" app
    minikube -p minikube image load "sre-hello:$v"
  fi
done

k apply -f kubernetes/app.yaml
k rollout status deployment/hello --timeout=90s
if ! k get pod load >/dev/null 2>&1; then
  k run load --image=sre-hello:v1 --image-pull-policy=Never --command -- sleep infinity
fi
k wait --for=condition=Ready pod/load --timeout=40s

read -r -p "Enter — манифест "
cat kubernetes/app.yaml

read -r -p "Enter — проверка сервиса "
k get pods
k get service hello
k exec load -- python -c 'import urllib.request; print(urllib.request.urlopen("http://hello/",timeout=3).read().decode())'

read -r -p "Enter — запуск экспериментов "
bash load/run.sh
