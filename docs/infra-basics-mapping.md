# Infra Basics Mapping: Linux, Networking, and the Current Repo

This table connects the practical OS and networking skills from the foundation week to the real work already implemented in this repository.

## Mapping table

| Foundation skill | Why it matters | Repo example | Practical command or check |
|---|---|---|---|
| Linux process and service inspection | You need to know whether a process is running before you assume the service is healthy | Docker Compose services, demo service restart, health checks | `ps aux`, `docker compose ps`, `docker compose logs` |
| Files and permissions | Broken permissions can block configs, certs, or app startup | cert generation and proxy configuration | `ls -l`, `chmod`, `chown` |
| DNS and host resolution | DNS determines whether traffic reaches the right backend | reverse-proxy host `demo.internal.test` | `dig`, `nslookup`, `curl --resolve` |
| HTTP and HTTPS basics | App health is measured at the HTTP layer, not just the port | `/live` and `/ready` endpoints | `curl -I`, `curl -v`, `curl --insecure` |
| TLS and certificates | HTTPS depends on correct certificate and hostname setup | local cert generation and proxy | `openssl x509 -text -noout` |
| Port checks and listeners | A port being open is not the same as a service being ready | `check_tcp_target` and demo service startup | `ss -tulpn`, `nc -vz` |
| Logs and troubleshooting | Recovery depends on understanding what failed | `docker compose logs redis`, `docker compose logs demo-service` | `docker compose logs`, `tail -f` |
| Scripted checks | Infra work is repeated and should be executable and reusable | `scripts/health_check.py`, smoke tests | Bash/Python health-check scripts |
| Service supervision | Services can be alive but not ready during restarts and failures | `docker compose restart demo-service` | `docker compose ps`, `curl /live`, `curl /ready` |
| Dependency awareness | The app may be alive while a required dependency is not ready | Redis/Postgres outage drills | `redis-cli PING`, `pg_isready` |

## How the foundation connects to the repo

### DNS and proxy behavior

The current repo demonstrates local DNS resolution and host mapping through the reverse proxy and `demo.internal.test` host. This is the exact place where OS/networking fundamentals become visible.

### TCP vs readiness

The health-check scripts and demo service show that a port can be open while the service is not actually ready. This is one of the key conceptual links between Linux/networking and distributed systems.

### Service restart and recovery

The service supervision drill shows the operational behavior you need to understand in Linux and container systems: a restarted service can be alive before it is ready to serve traffic.

### Dependency-aware traffic safety

The Redis and Postgres failure drills connect the OS/service basics back to architecture: a process can be running, but the service still fails because a required dependency is down.

## Recommended learning pattern

1. Practice the OS/networking skills in a minimal environment
2. Reproduce the same concept in the current repo
3. Write a short note explaining the link between the two
4. Re-run the smoke tests and confirm the same behavior in the service stack

This keeps the learning grounded in both fundamentals and real distributed-systems behavior.

## Suggested project flow

Use the foundation tasks as the prerequisite layer, then add:

- reverse proxy + TLS
- Redis/Postgres dependency-aware readiness
- service supervision and recovery drills
- CI/CD and platform automation

That sequence matches the overall roadmap and makes the learning progression feel intentional instead of random.
