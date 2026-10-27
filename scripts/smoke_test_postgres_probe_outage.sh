#!/usr/bin/env bash

set -euo pipefail

host_name="demo.internal.test"
https_url="https://${host_name}:8443"

echo "=== baseline: direct Postgres probe ==="
docker compose exec -T demo-service sh -lc 'pg_isready -h postgres -p 5432 -U appuser -d appdb'

echo "=== baseline: app health ==="
printf 'live: '\ncurl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/live" | head -n 20
printf '\nready: '\ncurl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/ready" | head -n 20

echo "\n=== stopping postgres ==="
docker compose stop postgres

echo "=== dependency probe while Postgres is down ==="
set +e
docker compose exec -T demo-service sh -lc 'pg_isready -h postgres -p 5432 -U appuser -d appdb'
probe_rc=$?
set -e
printf 'direct probe exit code: %s\n' "${probe_rc}"

echo "=== app readiness while Postgres is down ==="
printf 'live: '\ncurl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/live" | head -n 20
printf '\nready: '\ncurl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/ready" | head -n 20

echo "\n=== starting postgres ==="
docker compose start postgres

echo "=== dependency probe after recovery ==="
docker compose exec -T demo-service sh -lc 'pg_isready -h postgres -p 5432 -U appuser -d appdb'

echo "=== app readiness after recovery ==="
printf 'ready: '\ncurl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/ready" | head -n 20
