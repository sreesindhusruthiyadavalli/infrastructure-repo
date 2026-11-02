# Combined Dependency Failure Runbook

## Purpose

Use this runbook when multiple dependency failures happen in sequence or when you want the full recovery drill for the stack.

This is the end-to-end operational view of:
- reverse proxy health
- app liveness
- dependency-aware readiness
- Redis and Postgres recovery

## Symptoms

Typical observations:
- proxy is still reachable, but `/ready` fails
- `/live` stays healthy while dependencies are unhealthy
- readiness drops after Redis or Postgres outage
- full recovery takes place only after both dependencies return to healthy state

## Reproduce the full flow

From the repo root:

```bash
cd /Users/sryadava/Documents/Sruthi/Python/infrastructure-repo
./scripts/smoke_test_full_recovery_lab.sh
```

This script exercises the sequence:

1. bring the full stack up
2. confirm `/live` and `/ready` through the proxy
3. stop Redis and confirm readiness drops
4. restore Redis and confirm readiness returns
5. stop Postgres and confirm readiness drops again
6. restore Postgres and confirm full recovery

## Check the endpoints manually

Baseline:

```bash
curl -sS -i --resolve demo.internal.test:8443:127.0.0.1 --insecure https://demo.internal.test:8443/live
curl -sS -i --resolve demo.internal.test:8443:127.0.0.1 --insecure https://demo.internal.test:8443/ready
```

Redis outage:

```bash
docker compose stop redis
curl -sS -i --resolve demo.internal.test:8443:127.0.0.1 --insecure https://demo.internal.test:8443/live
curl -sS -i --resolve demo.internal.test:8443:127.0.0.1 --insecure https://demo.internal.test:8443/ready
```

Recovery:

```bash
docker compose start redis
curl -sS -i --resolve demo.internal.test:8443:127.0.0.1 --insecure https://demo.internal.test:8443/ready
```

Postgres outage:

```bash
docker compose stop postgres
curl -sS -i --resolve demo.internal.test:8443:127.0.0.1 --insecure https://demo.internal.test:8443/live
curl -sS -i --resolve demo.internal.test:8443:127.0.0.1 --insecure https://demo.internal.test:8443/ready
```

Recovery:

```bash
docker compose start postgres
curl -sS -i --resolve demo.internal.test:8443:127.0.0.1 --insecure https://demo.internal.test:8443/ready
```

## Container and log checks

```bash
docker compose ps
docker compose logs demo-service --tail=200
docker compose logs redis --tail=100
docker compose logs postgres --tail=100
```

## Interpretation

The app can be operationally alive while still unable to serve real traffic.

This is the exact distributed-systems pattern you are trying to model:
- port is open
- process is running
- dependency is broken
- readiness fails
- recovery returns readiness only after the dependency is healthy again

## Recovery checklist

Use this checklist before declaring the system healthy again:

- reverse proxy is healthy
- app container is running
- `/live` returns `200`
- Redis is healthy
- Postgres is healthy
- `/ready` returns `200`

## Success criteria

The combined recovery drill is complete when:
- Redis outage does not keep the app from being alive
- Redis outage causes readiness failure until recovery
- Postgres outage follows the same pattern
- final `/ready` returns `200` after both dependencies are restored

## Related scripts

```bash
./scripts/smoke_test_redis_and_postgres_probe_outage.sh
./scripts/smoke_test_proxy_lab_with_redis_and_postgres.sh
./scripts/smoke_test_service_supervision.sh
```
