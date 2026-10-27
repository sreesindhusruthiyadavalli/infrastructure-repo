#!/usr/bin/env bash

set -euo pipefail

host_name="demo.internal.test"
https_url="https://${host_name}:8443"

echo "=== baseline: direct Redis probe ==="
docker compose exec -T demo-service sh -lc 'redis-cli -h redis -p 6379 PING'

echo "=== baseline: app health ==="
printf 'live: '\ncurl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/live" | head -n 20
printf '\nready: '\ncurl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/ready" | head -n 20

echo "\n=== stopping redis ==="
docker compose stop redis

echo "=== dependency probe while Redis is down ==="
set +e
docker compose exec -T demo-service sh -lc 'redis-cli -h redis -p 6379 PING'
probe_rc=$?
set -e
printf 'direct probe exit code: %s\n' "${probe_rc}"

echo "=== app readiness while Redis is down ==="
printf 'live: '\ncurl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/live" | head -n 20
printf '\nready: '\ncurl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/ready" | head -n 20

echo "\n=== starting redis ==="
docker compose start redis

echo "=== dependency probe after recovery ==="
docker compose exec -T demo-service sh -lc 'redis-cli -h redis -p 6379 PING'

echo "=== app readiness after recovery ==="
printf 'ready: '\ncurl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/ready" | head -n 20
