#!/usr/bin/env bash

set -euo pipefail

host_name="demo.internal.test"
https_url="https://${host_name}:8443"

echo "=== baseline: direct dependency probes ==="
docker compose exec -T demo-service sh -lc 'redis-cli -h redis -p 6379 PING && pg_isready -h postgres -p 5432 -U appuser -d appdb'

echo "=== baseline: app health ==="
printf 'live: '\ncurl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/live" | head -n 20
printf '\nready: '\ncurl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/ready" | head -n 20

echo "\n=== stopping redis ==="
docker compose stop redis

echo "=== Redis probe while Redis is down ==="
set +e
docker compose exec -T demo-service sh -lc 'redis-cli -h redis -p 6379 PING'
redis_rc=$?
set -e
printf 'redis probe exit code: %s\n' "${redis_rc}"

echo "=== app readiness while Redis is down ==="
printf 'live: '\ncurl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/live" | head -n 20
printf '\nready: '\ncurl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/ready" | head -n 20

echo "\n=== starting redis ==="
docker compose start redis

echo "=== Redis probe after recovery ==="
docker compose exec -T demo-service sh -lc 'redis-cli -h redis -p 6379 PING'

echo "=== app readiness after Redis recovery ==="
printf 'ready: '\ncurl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/ready" | head -n 20

echo "\n=== stopping postgres ==="
docker compose stop postgres

echo "=== Postgres probe while Postgres is down ==="
set +e
docker compose exec -T demo-service sh -lc 'pg_isready -h postgres -p 5432 -U appuser -d appdb'
pg_rc=$?
set -e
printf 'postgres probe exit code: %s\n' "${pg_rc}"

echo "=== app readiness while Postgres is down ==="
printf 'live: '\ncurl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/live" | head -n 20
printf '\nready: '\ncurl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/ready" | head -n 20

echo "\n=== starting postgres ==="
docker compose start postgres

echo "=== Postgres probe after recovery ==="
docker compose exec -T demo-service sh -lc 'pg_isready -h postgres -p 5432 -U appuser -d appdb'

echo "=== app readiness after Postgres recovery ==="
printf 'ready: '\ncurl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/ready" | head -n 20
