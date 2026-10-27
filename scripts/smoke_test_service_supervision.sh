#!/usr/bin/env bash

set -euo pipefail

host_name="demo.internal.test"
https_url="https://${host_name}:8443"

printf '\n=== baseline checks ===\n'
printf 'live: '\ncurl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/live" | head -n 20
printf '\nready: '\ncurl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/ready" | head -n 20

printf '\n=== restarting demo-service to simulate supervision ===\n'
docker compose restart demo-service

printf '\n=== waiting for liveness to return after restart ===\n'
for _ in $(seq 1 20); do
  if curl -fsS --connect-timeout 1 --max-time 2 --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/live" >/tmp/demo_live_check.txt 2>/dev/null; then
    break
  fi
  echo "waiting for demo-service to come back..."
  sleep 1
done

printf '\n=== live after supervised restart ===\n'
curl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/live" | head -n 20

printf '\n=== ready after supervised restart ===\n'
curl -sS -i --resolve "${host_name}:8443:127.0.0.1" --insecure "${https_url}/ready" | head -n 20

printf '\n=== service status ===\n'
docker compose ps demo-service
