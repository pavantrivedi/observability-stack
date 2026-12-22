#!/usr/bin/env bash
# End-to-end check of a running stack: every component is up, rules are loaded, probes
# succeed, Grafana is provisioned, and an alert travels Alertmanager -> webhook receiver.
# Run from the repository root with GRAFANA_ADMIN_PASSWORD set.
set -euo pipefail

PROM="${PROM:-http://127.0.0.1:9090}"
AM="${AM:-http://127.0.0.1:9093}"
GRAFANA="${GRAFANA:-http://127.0.0.1:3000}"
: "${GRAFANA_ADMIN_PASSWORD:?set GRAFANA_ADMIN_PASSWORD}"

fail() { echo "FAIL: $*" >&2; exit 1; }

wait_for() {
  local name="$1" url="$2"
  for _ in $(seq 1 60); do
    if curl -fsS "${url}" >/dev/null 2>&1; then echo "ok: ${name} is ready"; return 0; fi
    sleep 2
  done
  fail "${name} did not become ready (${url})"
}

wait_for prometheus "${PROM}/-/ready"
wait_for alertmanager "${AM}/-/ready"
wait_for grafana "${GRAFANA}/api/health"

groups=$(curl -fsS "${PROM}/api/v1/rules" | jq '.data.groups | length')
[ "${groups}" -ge 3 ] || fail "expected at least 3 rule groups, found ${groups}"
echo "ok: ${groups} rule groups loaded"

echo "waiting for both synthetic probes to succeed..."
healthy=0
for _ in $(seq 1 45); do
  healthy=$(curl -fsS "${PROM}/api/v1/query" \
    --data-urlencode 'query=count(probe_success{job="blackbox-http"} == 1)' \
    | jq -r '.data.result[0].value[1] // "0"')
  [ "${healthy}" = "2" ] && break
  sleep 4
done
[ "${healthy}" = "2" ] || fail "expected 2 healthy probes, found ${healthy}"
echo "ok: 2 of 2 probes succeed"

curl -fsS -u "admin:${GRAFANA_ADMIN_PASSWORD}" "${GRAFANA}/api/datasources" \
  | jq -e 'any(.[]; .uid == "prometheus")' >/dev/null || fail "Prometheus datasource not provisioned"
echo "ok: Grafana datasource provisioned"

curl -fsS -u "admin:${GRAFANA_ADMIN_PASSWORD}" "${GRAFANA}/api/search?query=Observability" \
  | jq -e 'length >= 1' >/dev/null || fail "dashboard not provisioned"
echo "ok: Grafana dashboard provisioned"

# Send a synthetic page and confirm it reaches the webhook receiver via the route.
curl -fsS -X POST "${AM}/api/v2/alerts" -H 'Content-Type: application/json' \
  -d '[{"labels":{"alertname":"SmokeTestPage","severity":"page","instance":"smoke"},"annotations":{"summary":"smoke test"}}]' >/dev/null
echo "waiting for the page to be delivered..."
for _ in $(seq 1 30); do
  if grep -q 'SmokeTestPage' <<<"$(docker compose logs webhook-echo 2>/dev/null)"; then
    echo "ok: alert routed to the on-call receiver"
    echo "smoke test passed"
    exit 0
  fi
  sleep 3
done
fail "alert never reached the webhook receiver"
