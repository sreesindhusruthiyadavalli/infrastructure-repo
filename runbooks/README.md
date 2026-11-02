# Runbooks

This folder contains the operational playbooks for the demo infrastructure stack.

These runbooks complement the smoke tests in `scripts/` and the learning docs in `docs/`.

## Index

- [reverse-proxy-failure.md](reverse-proxy-failure.md) — reverse proxy and TLS routing failure
- [app-restart-recovery.md](app-restart-recovery.md) — app restart and discovery of liveness versus readiness
- [redis-outage.md](redis-outage.md) — Redis dependency outage and recovery
- [postgres-outage.md](postgres-outage.md) — Postgres dependency outage and recovery
- [combined-dependency-failure.md](combined-dependency-failure.md) — multiple dependency failures and full recovery flow

## How to use these runbooks

1. Reproduce the incident with the relevant smoke script.
2. Confirm the endpoint behavior with curl.
3. Check the container status and logs.
4. Use the recovery section to restore service.
5. Verify that readiness returns to 200 before treating the incident as resolved.

## Core rule

A service can be alive while it is not ready.

The operational signal is not only whether the port is open. The real signal is whether the service can serve traffic safely.

This is why the runbooks focus on: 
- liveness endpoint
- readiness endpoint
- dependency health
- recovery timeline
