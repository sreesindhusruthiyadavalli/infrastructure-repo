# App Restart and Recovery Runbook

## Purpose

Use this runbook when the demo service is restarted or when the app appears to come back but is not yet ready.

This is the clearest example of the difference between liveness and readiness.

## Symptoms

Typical observations:
- the process is back, but traffic still fails
- `/live` works before `/ready` works
- `docker compose restart demo-service` followed by brief readiness failures

## Reproduce the scenario

```bash
cd /Users/sryadava/Documents/Sruthi/Python/infrastructure-repo
docker compose restart demo-service
```

Then check in sequence:

```bash
curl -sS -i --resolve demo.internal.test:8443:127.0.0.1 --insecure https://demo.internal.test:8443/live
curl -sS -i --resolve demo.internal.test:8443:127.0.0.1 --insecure https://demo.internal.test:8443/ready
```

## What to expect

During the restart window, the service may temporarily show:
- `/live` = 200
- `/ready` = 503

This means:
- the process started
- the app is alive
- but it is not yet safe to serve traffic because dependencies or warmup checks are not ready

## Check the application state

```bash
docker compose ps demo-service
docker compose logs demo-service --tail=200
```

Look for:
- startup logs
- dependency connect failures
- warmup delays
- readiness gating

## Recovery steps

1. Wait for the process to finish startup.
2. Check `/live` to confirm the app is alive.
3. Check `/ready` to confirm dependencies are ready.
4. Only consider the recovery complete when `/ready` returns `200`.

Automation for this flow is already provided:

```bash
./scripts/smoke_test_service_supervision.sh
```

## Interpretation

This scenario is a real distributed-systems lesson:

- liveness tells you the process is running
- readiness tells you the service is actually usable

A process can recover before traffic is safe to route to it.

## Success criteria

The app is recovered when:
- `docker compose ps` shows the service as running
- `/live` returns `200`
- `/ready` returns `200`
- the proxy can route traffic without errors

## Related docs

- `docs/reverse-proxy-tls-lab.md`
- `docs/redis-dependency-readiness-lab.md`
