#!/usr/bin/env bash

set -euo pipefail

host_name="demo.internal.test"
https_url="https://${host_name}:8443"

wait_for_ready() {
  local attempts=${1:-30}
  for _ in $(seq 1 "$attempts"); do
    if curl -fsS --connect-timeout 1 --max-time 2 --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/ready" >/dev/null 2>&1; then
      return 0
    fi
    sleep 1
  done
  return 1
}

wait_for_live() {
  local attempts=${1:-20}
  for _ in $(seq 1 "$attempts"); do
    if curl -fsS --connect-timeout 1 --max-time 2 --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/live" >/dev/null 2>&1; then
      return 0
    fi
    sleep 1
  done
  return 1
}

echo "=== bringing the full stack up ==="
docker compose up -d --build --force-recreate

printf '\n=== baseline proxy: live ===\n'
curl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/live" | head -n 20
printf '\n=== baseline proxy: ready ===\n'
curl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/ready" | head -n 20

printf '\n=== outage 1: Redis failure ===\n'
docker compose stop redis

printf '\n== live while Redis is down ==\n'
curl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/live" | head -n 20

printf '\n== ready while Redis is down ==\n'
curl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/ready" | head -n 20

printf '\n=== recovery 1: Redis is back ===\n'
docker compose start redis
if ! wait_for_ready 30; then
  echo "Redis recovery did not restore readiness in time." >&2
  exit 1
fi
printf 'ready after Redis recovery: '\ncurl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/ready" | head -n 20

printf '\n=== outage 2: Postgres failure ===\n'
docker compose stop postgres

printf '\n== live while Postgres is down ==\n'
curl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/live" | head -n 20

printf '\n== ready while Postgres is down ==\n'
curl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/ready" | head -n 20

printf '\n=== recovery 2: Postgres is back ===\n'
docker compose start postgres
if ! wait_for_ready 30; then
  echo "Postgres recovery did not restore readiness in time." >&2
  exit 1
fi
printf 'ready after Postgres recovery: '\ncurl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/ready" | head -n 20

printf '\n=== service supervision summary ===\n'
docker compose ps
