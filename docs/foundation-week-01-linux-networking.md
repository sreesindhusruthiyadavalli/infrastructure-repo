# Foundation Week 1: Linux, Networking, and Scripting

This is the missing baseline layer before the container and platform work in this repository. It is intentionally kept alongside the current distributed-systems lab so the existing code remains stable while we add the fundamentals that support it.

## Goal

Build the practical Linux, networking, and scripting habits that make the current infrastructure work understandable and repeatable.

By the end of this week, you should be able to:

- navigate a Linux system and inspect services, ports, and logs
- explain the difference between a process being alive and a service being ready
- use `curl`, `openssl`, `ping`, `dig`, `ss`, and `ps` to troubleshoot service behavior
- write small shell or Python scripts to validate health and diagnose failures
- map the OS/networking concepts back to Docker Compose, reverse proxy, and dependency-aware readiness

## What to learn

### Linux fundamentals

- file permissions and ownership
- process inspection (`ps`, `top`, `pgrep`)
- service status and startup behavior
- log files and service logs
- shell scripting basics

### Networking basics

- DNS resolution and `/etc/hosts`
- HTTP and HTTPS basics
- TLS certificate inspection
- port checks and listening sockets
- routing, NAT, and local network troubleshooting basics
- understanding why a port can be open but a service may still be unready

### Scripting basics

- Bash loops, conditionals, and return codes
- Python scripts for health-validation checks
- writing small reusable scripts for local verification and smoke tests

## Week 1-2 hands-on project plan

### Project 1: Linux basics lab

Build or use a local Ubuntu or Debian VM/container and practice the following.

This is the concrete mini-lab you should work through before moving back into the distributed-systems repo.

#### Step 1: inspect the system and permissions

```bash
whoami
id
pwd
ls -l /
ls -l /var/log
```

Expected output pattern:

- your username and user id
- a directory listing showing files and folders
- `/var/log` visible with permissions and ownership information

What to notice:

- who owns the files and directories
- whether the current user can read or modify them
- how permissions affect service access and troubleshooting

#### Step 2: inspect running processes

```bash
ps aux | head -n 20
ps -ef | grep ssh
```

Expected output pattern:

- a process list showing running services and system processes
- one or more `ssh`/service entries if present

What to notice:

- a service can be present but not healthy
- process state and process ownership matter when diagnosing issues

#### Step 3: inspect service status and logs

```bash
systemctl status ssh 2>/dev/null || service ssh status 2>/dev/null || echo "ssh service not installed"
ls -l /var/log
ls -l /var/log/syslog 2>/dev/null || ls -l /var/log/messages 2>/dev/null || echo "no system log file found"
tail -n 20 /var/log/syslog 2>/dev/null || tail -n 20 /var/log/messages 2>/dev/null || echo "no log content to show"
```

Expected output pattern:

- service status or “not installed”
- log files listed
- recent log lines from the system log

What to notice:

- logs are often the first place to diagnose startup and dependency failures
- a process may be running while the real issue is in logs or config

#### Step 4: test a listening port

```bash
ss -tulpn | head -n 50
nc -vz localhost 22 2>/dev/null || echo "port 22 not listening"
```

Expected output pattern:

- a table of listening ports
- either a successful connection or a clear “not listening” message

What to notice:

- port-open is only one layer of health
- it does not prove the service is ready to serve real traffic

#### Step 5: write your first health-check script

Create a file called `check_port.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail

port="${1:-80}"

if command -v nc >/dev/null 2>&1; then
  if nc -z 127.0.0.1 "$port" >/dev/null 2>&1; then
    echo "PORT $port is listening"
    exit 0
  else
    echo "PORT $port is not listening"
    exit 1
  fi
else
  echo "nc is not installed"
  exit 2
fi
```

Run it:

```bash
chmod +x check_port.sh
./check_port.sh 22
./check_port.sh 8080
```

Expected output pattern:

- port 22 may print “is listening”
- port 8080 should likely print “not listening” if nothing is bound there

What to notice:

- this script is a simple operational health check
- this is the same kind of thinking used later in the container and proxy lab

#### Step 6: write a simple HTTP health-check script

Create a file called `check_http.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail

url="${1:-http://127.0.0.1:80}"

status=$(curl -sS -o /tmp/check_http_body.txt -w "%{http_code}" "$url" || true)

printf 'HTTP status: %s\n' "$status"
if [[ "$status" =~ ^2|3 ]]; then
  echo "endpoint responded successfully"
  exit 0
else
  echo "endpoint failed"
  exit 1
fi
```

Run it:

```bash
chmod +x check_http.sh
./check_http.sh http://127.0.0.1:80
```

Expected output pattern:

- a status code such as `200`, `301`, or `403`
- or a failure message if the endpoint is unavailable

What to notice:

- HTTP checks tell you more than port checks
- the app may respond differently than the port state suggests

#### Step 7: review what you learned

Write a short note in your `infra-basics-lab` folder:

- what port checks prove
- what HTTP checks prove
- why a service can be alive but not ready
- how this matches the later Docker and proxy lab

Deliverable:
- a small `infra-basics-lab` folder with shell scripts, notes, and a short recap

### Project 2: Networking and DNS lab

Practice the networking behaviors that matter in the current infrastructure repo:

1. DNS and host resolution
   - local `/etc/hosts` override
   - `curl --resolve` examples
   - `dig` and `nslookup` for name resolution

2. Port and service checks
   - `ss -tulpn`
   - `nc -vz` or equivalent
   - compare raw socket reachability to application readiness

3. TLS and certificates
   - inspect a certificate with `openssl x509 -text -noout`
   - compare cert SANs and hostnames
   - map this to the reverse proxy and local certificate setup in the repo

4. HTTP verification
   - `curl -I`, `curl -v`, `curl --resolve`, `--insecure`
   - check redirect behavior and HTTPS handling

Deliverable:
- notes or scripts showing how DNS, HTTP, TLS, and ports affect a service’s health

### Project 3: Scripting for infra diagnostics

Build a minimal script set like:

- `check_port.sh` to test whether a port is listening
- `check_http.sh` to test an endpoint and show status code and headers
- `summarize_logs.py` to parse failed requests or log lines and show counts by error type

This is the scripting layer that supports the rest of the infrastructure repo.

## Why this matters for the current repo

This foundation makes the current distributed systems work easier to understand:

- DNS and `/etc/hosts` explain the `demo.internal.test` reverse-proxy setup
- HTTP/TLS explains the proxy and certificate flow
- port checks explain why TCP success is not the same as readiness
- logs explain how to debug service startup and dependency failures
- scripts explain how the existing smoke tests and health-check scripts are really operational tools

## Mapping to the current repo

Use the short bridge doc at [docs/infra-basics-mapping.md](docs/infra-basics-mapping.md) if you want a quick cross-reference from these basics back to the current infrastructure lab.

## Suggested learning sequence

1. Learn Linux basics and process inspection
2. Practice DNS and port checks
3. Practice HTTP and TLS troubleshooting
4. Write a small health-check script
5. Map those skills back to the current infra repo

## Deliverable workflow

Use a simple folder structure like:

```text
infra-basics-lab/
  README.md
  linux/
  networking/
  scripts/
  notes/
```

This keeps the foundational work separate from the current service lab, while still making the connection explicit.

## Recommended next step

After finishing this foundation block, continue with the repo’s existing stack:

- Docker Compose
- dependency-aware readiness
- proxy/TLS lab
- service supervision
- CI/CD

This creates a proper progression: fundamentals first, then platform behaviors, then automation and deployment.
