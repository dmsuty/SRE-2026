#!/bin/bash
set -e
cd "$(dirname "$0")"

k() { kubectl --context minikube -n sre-hw1 "$@"; }

# v1
k apply -f kubernetes/app.yaml
k rollout status deployment/hello

read -r -p "Enter — манифест "
cat kubernetes/app.yaml

read -r -p "Enter — проверка сервиса "
k get pods
k get service hello
k exec load -- python -c 'import urllib.request; print(urllib.request.urlopen("http://hello/",timeout=3).read().decode())'

read -r -p "Enter — запуск экспериментов "
bash load/run.sh
