#!/bin/bash
set -eo pipefail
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

logs=$(mktemp -d)

stamp() { date -u '+%Y-%m-%dT%H:%M:%SZ'; }

snapshot() {
  stamp
  k get pods -l app=hello -o wide
  k get deployment hello
  k get endpointslice -l kubernetes.io/service-name=hello -o jsonpath='{range .items[*].endpoints[*]}{.targetRef.name}{" ready="}{.conditions.ready}{"\n"}{end}'
}

toggle() {
  echo "$(stamp) POST $1 $pod"
  k exec "$pod" -- python -c "import urllib.request as u; print(u.urlopen('http://localhost:8080/$1', data=b'').read())"
}

experiment() {
  k rollout status deployment/hello --timeout=60s
  pod=$(k get pod -l app=hello -o jsonpath='{.items[0].metadata.name}')
  snapshot
  k exec -i load -- python -u - 25 < load/load.py |
    tee "$logs/$1.csv" |
    awk -F, 'NR%15==2 || (NR>1 && $2!=200) {print; fflush()}' >&2 &
  pid=$!
  sleep 4
  test "$(wc -l < "$logs/$1.csv")" -gt 15
  case "$1" in
    deletion)
      echo "$(stamp) delete $pod"
      k delete pod "$pod" --wait=false
      snapshot
      k rollout status deployment/hello --timeout=45s
      ;;
    readiness)
      toggle unready
      k wait --for=condition=Ready=false "pod/$pod" --timeout=10s
      snapshot
      sleep 8
      toggle ready-on
      k wait --for=condition=Ready "pod/$pod" --timeout=10s
      ;;
    rollout)
      echo "$(stamp) v1 -> v2"
      k set image deployment/hello hello=sre-hello:v2
      sleep 2
      snapshot
      sleep 5
      snapshot
      k rollout status deployment/hello --timeout=45s
      ;;
  esac
  snapshot
  wait "$pid"
  snapshot
  awk -F, 'NR>1 {n[$2" "$3" "$4]++} END {print "total",NR-1; for(i in n) print i,n[i]}' "$logs/$1.csv"
}

read -r -p "Enter — 1/3 Удаление Pod "
experiment deletion | tee "$logs/deletion.log"

read -r -p "Enter — 2/3 Отказ готовности "
experiment readiness | tee "$logs/readiness.log"

read -r -p "Enter — 3/3 Обновление v1 → v2 "
experiment rollout | tee "$logs/rollout.log"

for file in "$logs"/*.csv; do
  awk -F, 'NR>1 && $2!=200 {errors++} END {n=split(FILENAME, parts, "/"); print parts[n], "requests", NR-1, "errors", errors+0}' "$file"
done
echo "Логи в $logs"
