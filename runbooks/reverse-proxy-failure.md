# Reverse Proxy Failure Runbook

## Purpose

Use this runbook when the proxy is failing or returning errors even though the backend service may still be running.

This covers:
- TLS termination issues
- HTTP redirect problems
- proxy-to-backend resolution issues
- service supervision after restart

## Symptoms

Typical observations:
- `curl` to the public host fails with connection reset, TLS errors, or `502`
- the app may be live but the proxy cannot route traffic correctly
- `docker compose ps` shows the backend as running while the proxy fails

## What to check first

From the repo root:

```bash
cd /Users/sryadava/Documents/Sruthi/Python/infrastructure-repo
docker compose ps
```

Then inspect logs:

```bash
docker compose logs reverse-proxy --tail=200
docker compose logs demo-service --tail=200
```

Check whether the proxy is able to resolve the backend:

```bash
curl -I --resolve demo.internal.test:8081:127.0.0.1 http://demo.internal.test:8081/live
curl -sS -i --resolve demo.internal.test:8443:127.0.0.1 --insecure https://demo.internal.test:8443/live
```

## Expected behavior

If the reverse proxy is healthy:
- plain HTTP should redirect to HTTPS
- HTTPS should reach the app through the proxy
- `/live` should return a successful response
- `/ready` should return `200` once dependencies are healthy

## Decision tree

### Case A: reverse-proxy container is unhealthy or exited

```bash
docker compose restart reverse-proxy
docker compose logs reverse-proxy
```

Then recheck:

```bash
curl -sS -i --resolve demo.internal.test:8443:127.0.0.1 --insecure https://demo.internal.test:8443/live
```

### Case B: proxy is running but backend DNS lookup fails

Check the generated Nginx config:

```bash
docker compose exec reverse-proxy nginx -T | grep resolver -n
```

If the resolver is wrong or missing, rebuild the stack and verify the startup hook is active:

```bash
docker compose up -d --build --force-recreate reverse-proxy
```

### Case C: TLS certificate is invalid or the hostname does not match

Generate local certs again:

```bash
./scripts/generate_local_certs.sh
```

Verify the certificate subject and SAN names:

```bash
openssl x509 -in proxy-lab/certs/demo.internal.test.crt -text -noout | grep -A2 "Subject"
openssl x509 -in proxy-lab/certs/demo.internal.test.crt -text -noout | grep -A2 "DNS:"
```

## Recovery actions

1. Confirm proxy is up.
2. Confirm backend is reachable from inside the Compose network.
3. Confirm `/live` and `/ready` pass through the proxy.
4. Restart only the affected service if needed.

Typical recovery sequence:

```bash
docker compose restart reverse-proxy
docker compose restart demo-service
curl -sS -i --resolve demo.internal.test:8443:127.0.0.1 --insecure https://demo.internal.test:8443/live
curl -sS -i --resolve demo.internal.test:8443:127.0.0.1 --insecure https://demo.internal.test:8443/ready
```

## Success criteria

The incident is resolved only when:
- reverse-proxy container is healthy
- backend app is reachable via proxy
- `/live` returns `200`
- `/ready` returns `200` when dependencies are healthy

## Related script

```bash
./scripts/smoke_test_proxy_lab.sh
```
