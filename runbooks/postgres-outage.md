# Postgres Outage Runbook

## Purpose

Use this runbook when Postgres becomes unavailable or unhealthy.

This is the same operational pattern as the Redis case, except the dependency is the database rather than the cache.

## Symptoms

Typical observations:
- the app remains alive
- `/live` responds successfully
- `/ready` returns `503`
- Postgres container is stopped or unhealthy

## Reproduce the outage

```bash
cd /Users/sryadava/Documents/Sruthi/Python/infrastructure-repo
docker compose stop postgres
```

Check the service behavior:

```bash
curl -sS -i --resolve demo.internal.test:8443:127.0.0.1 --insecure https://demo.internal.test:8443/live
curl -sS -i --resolve demo.internal.test:8443:127.0.0.1 --insecure https://demo.internal.test:8443/ready
```

## Expected result

The app should show the same pattern as Redis:
- process is alive
- database is unavailable
- `/live` still works
- `/ready` fails because the app is no longer traffic-safe

## Verify the dependency state

```bash
docker compose ps postgres
docker compose logs postgres --tail=100
```

Check the app logs as well:

```bash
docker compose logs demo-service --tail=200
```

## Recovery steps

Bring Postgres back:

```bash
docker compose start postgres
```

Then verify readiness again:

```bash
curl -sS -i --resolve demo.internal.test:8443:127.0.0.1 --insecure https://demo.internal.test:8443/ready
```

## Automation

```bash
./scripts/smoke_test_postgres_probe_outage.sh
./scripts/smoke_test_proxy_lab_with_postgres.sh
```

## Success criteria

Recovery is complete when:
- Postgres passes its healthcheck
- the app can reconnect successfully
- `/ready` returns `200`
- the reverse proxy sees a healthy app again

## Key lesson

Database downtime is a readiness issue, not necessarily a process crash.

A stream of successful TCP or HTTP connections to the app port does not prove that the app can serve real work.
