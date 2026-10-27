#!/usr/bin/env python3

from __future__ import annotations

import argparse
import os
import shutil
import socket
import subprocess
import time
from http.server import BaseHTTPRequestHandler, HTTPServer


def check_redis_dependency(redis_host: str = "redis", redis_port: int = 6379, timeout: float = 1.0) -> bool:
    redis_cli = shutil.which("redis-cli")
    if redis_cli:
        try:
            result = subprocess.run(
                [redis_cli, "-h", redis_host, "-p", str(redis_port), "PING"],
                capture_output=True,
                text=True,
                timeout=timeout,
                check=False,
            )
            output = (result.stdout or "") + (result.stderr or "")
            return result.returncode == 0 and "PONG" in output
        except (OSError, subprocess.TimeoutExpired):
            return False

    try:
        with socket.create_connection((redis_host, redis_port), timeout=timeout) as sock:
            sock.settimeout(timeout)
            sock.sendall(b"PING\r\n")
            response = sock.makefile("rb").readline()
            return response.strip() == b"+PONG"
    except OSError:
        return False


def check_postgres_dependency(
    postgres_host: str = "postgres",
    postgres_port: int = 5432,
    timeout: float = 1.0,
    postgres_user: str | None = None,
    postgres_db: str | None = None,
) -> bool:
    postgres_user = postgres_user or os.getenv("POSTGRES_USER", "appuser")
    postgres_db = postgres_db or os.getenv("POSTGRES_DB", "appdb")
    pg_isready = shutil.which("pg_isready")
    if pg_isready:
        try:
            result = subprocess.run(
                [pg_isready, "-h", postgres_host, "-p", str(postgres_port), "-U", postgres_user, "-d", postgres_db],
                capture_output=True,
                text=True,
                timeout=timeout,
                check=False,
            )
            return result.returncode == 0
        except (OSError, subprocess.TimeoutExpired):
            return False

    try:
        with socket.create_connection((postgres_host, postgres_port), timeout=timeout) as sock:
            sock.settimeout(timeout)
            time.sleep(0.05)
            return True
    except OSError:
        return False


def build_handler(started_at: float, ready_after: float, redis_host: str, redis_port: int, postgres_host: str, postgres_port: int):
    class DemoHandler(BaseHTTPRequestHandler):
        def do_GET(self):
            elapsed = time.monotonic() - started_at
            redis_ready = check_redis_dependency(redis_host=redis_host, redis_port=redis_port)
            postgres_ready = check_postgres_dependency(postgres_host=postgres_host, postgres_port=postgres_port)

            if self.path == "/live":
                self.send_response(200)
                self.end_headers()
                self.wfile.write(b"live")
                return

            if self.path == "/ready":
                if elapsed >= ready_after and redis_ready and postgres_ready:
                    self.send_response(200)
                    self.end_headers()
                    self.wfile.write(b"ready")
                else:
                    self.send_response(503)
                    self.end_headers()
                    if elapsed < ready_after:
                        self.wfile.write(b"warming up")
                    elif not redis_ready:
                        self.wfile.write(b"redis unavailable")
                    elif not postgres_ready:
                        self.wfile.write(b"postgres unavailable")
                    else:
                        self.wfile.write(b"dependencies unavailable")
                return

            self.send_response(404)
            self.end_headers()
            self.wfile.write(b"not found")

        def log_message(self, format, *args):
            return

    return DemoHandler


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="Demo service that is live before it becomes ready")
    parser.add_argument("--host", default="127.0.0.1", help="listen host")
    parser.add_argument("--port", type=int, default=8080, help="listen port")
    parser.add_argument("--ready-after", type=float, default=5.0, help="seconds before /ready returns 200")
    parser.add_argument("--redis-host", default=os.getenv("REDIS_HOST", "redis"), help="hostname of Redis dependency")
    parser.add_argument("--redis-port", type=int, default=int(os.getenv("REDIS_PORT", "6379")), help="TCP port of Redis dependency")
    parser.add_argument("--postgres-host", default=os.getenv("POSTGRES_HOST", "postgres"), help="hostname of PostgreSQL dependency")
    parser.add_argument("--postgres-port", type=int, default=int(os.getenv("POSTGRES_PORT", "5432")), help="TCP port of PostgreSQL dependency")
    return parser


def main() -> int:
    args = build_parser().parse_args()
    started_at = time.monotonic()
    server = HTTPServer(
        (args.host, args.port),
        build_handler(
            started_at,
            args.ready_after,
            args.redis_host,
            args.redis_port,
            args.postgres_host,
            args.postgres_port,
        ),
    )
    print(
        f"demo service listening on http://{args.host}:{args.port} with /live ready immediately, /ready after {args.ready_after}s, Redis at {args.redis_host}:{args.redis_port}, Postgres at {args.postgres_host}:{args.postgres_port}"
    )
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())