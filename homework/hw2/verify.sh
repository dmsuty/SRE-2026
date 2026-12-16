#!/usr/bin/env bash
set -euo pipefail
k() { kubectl --context minikube -n sre-hw2 "$@"; }
k rollout status deployment/greeting --timeout=90s
pod=$(k get pods -l app=greeting --field-selector=status.phase=Running -o jsonpath='{.items[0].metadata.name}')
identity() {
  k get pod "$pod" -o jsonpath='{.metadata.name}{" uid="}{.metadata.uid}{" restarts="}{.status.containerStatuses[0].restartCount}{" container="}{.status.containerStatuses[0].containerID}{" image="}{.spec.containers[0].image}'
}
before=$(identity)
echo "$before"
k exec -i "$pod" -- python - <<'PY'
from http.client import HTTPConnection
import json

def get(path, expected=200):
    conn = HTTPConnection("127.0.0.1", 8080, timeout=2)
    conn.request("GET", path)
    response = conn.getresponse()
    body = response.read().decode().strip()
    print(path, response.status, body)
    conn.close()
    assert response.status == expected
    return body

for enabled in (None, True, False):
    if enabled is not None:
        get("/admin/feature?enabled=" + str(enabled).lower())
    assert get("/message") == ("Hello, SRE!" if enabled else "hello")
    assert json.loads(get("/feature/status")) == {"new-greeting": bool(enabled)}
get("/admin/feature?enabled=invalid", 400)
assert get("/message") == "hello"
PY
after=$(identity)
echo "$after"
test "$before" = "$after"
echo "Same Pod and container, restart count unchanged"
