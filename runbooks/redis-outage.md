# Redis Outage Runbook

## Purpose

Use this runbook when Redis becomes unavailable or unhealthy.

This is a dependency outage case. The app process may stay alive, but the service should not be considered ready.

## Symptoms

Typical observations:
- `/live` still returns `200`
- `/ready` returns `503`
- Redis container is stopped, unhealthy, or disconnected

## Reproduce the outage

```bash
cd /Users/sryadava/Documents/Sruthi/Python/infrastructure-repo
docker compose stop redis
```

Check endpoints:

```bash
curl -sS -i --resolve demo.internal.test:8443:127.0.0.1 --insecure https://demo.internal.test:8443/live
curl -sS -i --resolve demo.internal.test:8443:127.0.0.1 --insecure https://demo.internal.test:8443/ready
```

## Expected result

The service is expected to behave like this:
- app process is alive
- Redis dependency is unavailable
- `/live` remains successful
- `/ready` fails because it cannot safely handle traffic without Redis

## Verify the dependency health

```bash
docker compose ps redis
docker compose logs redis --tail=100
```

Also confirm the app sees the same issue:

```bash
docker compose logs demo-service --tail=200
```

## Recovery steps

Start Redis again:

```bash
docker compose start redis
```

Then recheck readiness:

```bash
curl -sS -i --resolve demo.internal.test:8443:127.0.0.1 --insecure https://demo.internal.test:8443/ready
```

You should see readiness return to `200` after the dependency is healthy again.

## Automation

```bash
./scripts/smoke_test_redis_probe_outage.sh
./scripts/smoke_test_proxy_lab_with_redis.sh
```

## Success criteria

Recovery is complete when:
- Redis healthcheck passes
- the app can connect to Redis again
- `/ready` returns `200`
- the service is routed normally by the proxy

## Key lesson

Redis downtime is not the same as service crash.

The real failure signal is dependency-aware readiness, not simple port availability.
