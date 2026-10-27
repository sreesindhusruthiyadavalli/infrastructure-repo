# Dependency-Aware Readiness Lab

This lab turns the live-vs-ready learning into a realistic distributed-systems exercise.

The core idea is simple: a service process may still be alive while it is not ready to serve traffic because one or more dependencies are failing. That is the difference between liveness and readiness in practice.

## What you will learn

1. What `depends_on` does in Compose
2. What `condition: service_healthy` means
3. The difference between liveness and readiness probes
4. How a service can be alive but still not ready
5. How to exercise a real failure and recovery cycle with Redis and Postgres

## Files involved in this lab

- `docker-compose.yml`: defines Redis, Postgres, the startup dependency order, and service health checks
- `scripts/demo_service.py`: checks dependency reachability and changes `/ready` accordingly
- `scripts/smoke_test_proxy_lab_with_redis.sh`: Redis failure/recovery drill
- `scripts/smoke_test_proxy_lab_with_postgres.sh`: Postgres failure/recovery drill
- `tests/test_health_check.py`: verifies the liveness/readiness behavior and dependency checks locally
- `docs/reverse-proxy-tls-lab.md`: the earlier reverse proxy and TLS context for the service setup

## Why this matters

A service can be running but not usable if it depends on Redis, Postgres, or any other upstream component.

The usual production pattern is:

- the process is alive
- a dependency is not reachable
- therefore the service is not ready to serve traffic

This is why checking only a port or process state is not enough.

## Code behavior in the demo service

The demo service in `scripts/demo_service.py` implements two endpoints:

- `/live`: returns `200` if the process is alive
- `/ready`: returns `200` only when:
  - the startup wait window is complete, and
  - Redis is reachable, and
  - Postgres is reachable

If either dependency is unavailable, `/ready` returns `503` even though `/live` still works.

That maps directly to the distributed-systems idea:

- liveness = is the process alive?
- readiness = is it ready to handle real work?

## `depends_on` and `condition: service_healthy`

In `docker-compose.yml`, the app service is configured like this:

```yaml
depends_on:
  redis:
    condition: service_healthy
  postgres:
    condition: service_healthy
```

This means:

- start the Redis container
- wait until its healthcheck passes
- start the Postgres container
- wait until its healthcheck passes
- then start the dependent service

This is a startup ordering rule.

It is not the same as the runtime readiness of the application itself.

### What is `service_healthy`?

It means the dependency has passed its healthcheck.

For Redis:

```yaml
healthcheck:
  test: ["CMD", "redis-cli", "ping"]
  interval: 5s
  timeout: 2s
  retries: 5
  start_period: 2s
```

For Postgres:

```yaml
healthcheck:
  test: ["CMD-SHELL", "pg_isready -U appuser -d appdb"]
  interval: 5s
  timeout: 2s
  retries: 5
  start_period: 5s
```

If those commands succeed, the dependency is marked healthy.

### `service_started` vs `service_healthy`

The common Compose conditions are:

- `service_started`: start after the dependency container has started
- `service_healthy`: start after the dependency has passed its healthcheck

This is a startup concern, not a runtime request-serving concern.

## LivenessProbe vs ReadinessProbe

This is the same idea in orchestrators such as Kubernetes.

### LivenessProbe

This checks whether the process is still alive.

Typical meaning:

- if the process is dead, restart it
- if it is alive, keep it running

This is not a proof that the service can handle traffic.

### ReadinessProbe

This checks whether the service is ready to receive traffic.

Typical meaning:

- it may not be ready while warming up
- it may not be ready while a dependency is down
- traffic should be routed away from it until it is ready

### In plain language

- liveness: “is the app still running?”
- readiness: “can this app serve real work right now?”

A service can be live but not ready.

That is exactly what this lab demonstrates.

## Step-by-step experiment

Run the stack:

```bash
cd /Users/sryadava/Documents/Sruthi/Python/infrastructure-repo
docker compose up -d --build
```

Check the endpoints:

```bash
curl -sS -i --resolve 'demo.internal.test:8443:127.0.0.1' --insecure 'https://demo.internal.test:8443/live'
curl -sS -i --resolve 'demo.internal.test:8443:127.0.0.1' --insecure 'https://demo.internal.test:8443/ready'
```

Expected result:

- `/live` returns `200`
- `/ready` returns `200` once warmup finishes and both dependencies are reachable

### Redis failure mode

Stop Redis:

```bash
docker compose stop redis
```

Then check:

```bash
curl -sS -i --resolve 'demo.internal.test:8443:127.0.0.1' --insecure 'https://demo.internal.test:8443/live'
curl -sS -i --resolve 'demo.internal.test:8443:127.0.0.1' --insecure 'https://demo.internal.test:8443/ready'
```

Expected result:

- `/live` still returns `200`
- `/ready` returns `503 Service Unavailable`

That is the key learning moment.

It proves the service is alive but not ready because Redis is down.

### Redis recovery

Start Redis again:

```bash
docker compose start redis
```

Check readiness again:

```bash
curl -sS -i --resolve 'demo.internal.test:8443:127.0.0.1' --insecure 'https://demo.internal.test:8443/ready'
```

Expected result:

- `/ready` returns `200`

### Postgres failure and recovery

The same pattern applies to Postgres: a live app can remain live while `/ready` fails because the dependency is unavailable.

The dedicated Postgres smoke script covers the full sequence:

```bash
./scripts/smoke_test_proxy_lab_with_postgres.sh
```

This script shows the same learning arc as Redis:

- app stays alive
- readiness becomes `503` while Postgres is down
- readiness returns to `200` after Postgres recovers

## Smoke test scripts for this lab

We added dedicated scripts for each dependency drill:

- `scripts/smoke_test_proxy_lab_with_redis.sh`
- `scripts/smoke_test_proxy_lab_with_postgres.sh`

Usage:

```bash
./scripts/smoke_test_proxy_lab_with_redis.sh
./scripts/smoke_test_proxy_lab_with_postgres.sh
```

These scripts intentionally show the lifecycle we want to teach:

1. baseline liveness and readiness
2. dependency shutdown
3. readiness failure while liveness remains healthy
4. dependency restart
5. readiness recovery

## Combined failure/recovery drill

This is the full learning pattern for both dependencies together:

```bash
cd /Users/sryadava/Documents/Sruthi/Python/infrastructure-repo

echo '--- normal startup ---'
docker compose up -d --build --force-recreate

echo '--- live ---'
curl -sS -i --resolve 'demo.internal.test:8443:127.0.0.1' --insecure 'https://demo.internal.test:8443/live'

echo '--- ready ---'
curl -sS -i --resolve 'demo.internal.test:8443:127.0.0.1' --insecure 'https://demo.internal.test:8443/ready'

echo '--- stop redis ---'
docker compose stop redis

echo '--- live while redis down ---'
curl -sS -i --resolve 'demo.internal.test:8443:127.0.0.1' --insecure 'https://demo.internal.test:8443/live'

echo '--- ready while redis down ---'
curl -sS -i --resolve 'demo.internal.test:8443:127.0.0.1' --insecure 'https://demo.internal.test:8443/ready'

echo '--- start redis ---'
docker compose start redis

echo '--- ready after redis restart ---'
curl -sS -i --resolve 'demo.internal.test:8443:127.0.0.1' --insecure 'https://demo.internal.test:8443/ready'

echo '--- stop postgres ---'
docker compose stop postgres

echo '--- live while postgres down ---'
curl -sS -i --resolve 'demo.internal.test:8443:127.0.0.1' --insecure 'https://demo.internal.test:8443/live'

echo '--- ready while postgres down ---'
curl -sS -i --resolve 'demo.internal.test:8443:127.0.0.1' --insecure 'https://demo.internal.test:8443/ready'

echo '--- start postgres ---'
docker compose start postgres

echo '--- ready after postgres restart ---'
curl -sS -i --resolve 'demo.internal.test:8443:127.0.0.1' --insecure 'https://demo.internal.test:8443/ready'
```

This is the combined Redis + Postgres failure/recovery drill and is the clearest way to learn dependency-aware readiness.

## The big lesson

This is the heart of distributed systems reliability:

- startup ordering helps avoid boot races
- health checks make dependency readiness visible
- runtime probes tell us whether the service should receive traffic
- a dependency outage can make a service live but not ready
- recovery is not just “process is running”; it is “the dependency is back and readiness is restored”

That is the difference between a process that is running and a service that is actually safe to route traffic to.

## Practice prompts

1. Change the warmup time in `docker-compose.yml` and observe the readiness delay.
2. Stop Redis and confirm `/live` remains `200` while `/ready` fails.
3. Stop Postgres and confirm `/live` remains `200` while `/ready` fails.
4. Compare `depends_on` startup behavior with runtime `/ready` behavior.
5. Explain the difference between Compose startup gating and Kubernetes readiness checks.
6. Write down the sequence of events: startup -> dependencies healthy -> ready -> dependency fails -> not ready -> dependency recovers -> ready again.
