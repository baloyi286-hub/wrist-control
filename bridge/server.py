#!/usr/bin/env python3
"""Temporary Android TV bridge, intended only for a trusted local network."""
import argparse
import hmac
import ipaddress
import json
import secrets
import subprocess
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

KEYS = {"up": 19, "down": 20, "left": 21, "right": 22, "enter": 23,
        "volumeUp": 24, "volumeDown": 25, "back": 4, "home": 3}

class Remote:
    def __init__(self, serial, dry_run=False):
        self.serial = serial
        self.dry_run = dry_run
        self.lock = threading.Lock()
    def run(self, *args):
        if self.dry_run:
            return
        result = subprocess.run(["adb", "-s", self.serial, *args], capture_output=True,
                                text=True, timeout=4, check=True)
        if args == ("get-state",) and result.stdout.strip() != "device":
            raise RuntimeError("TV is not connected")
    def health(self):
        with self.lock:
            self.run("get-state")
        return "Demo bridge ready" if self.dry_run else "TV connected"
    def command(self, command):
        if command not in KEYS:
            raise ValueError("Unknown command")
        with self.lock:
            self.run("shell", "input", "keyevent", str(KEYS[command]))
        return ("Demo: " if self.dry_run else "Sent: ") + command

def handler(remote, token):
    class Handler(BaseHTTPRequestHandler):
        def respond(self, code, ok, message):
            data = json.dumps({"ok": ok, "message": message}).encode()
            self.send_response(code)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)
        def authorized(self):
            supplied = self.headers.get("Authorization", "").encode()
            if not hmac.compare_digest(supplied, ("Bearer " + token).encode()):
                self.respond(401, False, "Invalid bridge token")
                return False
            return True
        def do_GET(self):
            if not self.authorized(): return
            if self.path != "/health":
                return self.respond(404, False, "Not found")
            try: self.respond(200, True, remote.health())
            except (OSError, subprocess.SubprocessError, RuntimeError):
                self.respond(503, False, "Check ADB TV connection")
        def do_POST(self):
            if not self.authorized(): return
            if self.path != "/command":
                return self.respond(404, False, "Not found")
            try:
                length = int(self.headers.get("Content-Length", "0"))
                if not 0 < length <= 512: raise ValueError("Invalid length")
                data = json.loads(self.rfile.read(length))
                command = data["command"]
                if not isinstance(command, str): raise ValueError("Invalid command")
                result = remote.command(command)
            except (ValueError, KeyError, TypeError):
                return self.respond(400, False, "Invalid command")
            except (OSError, subprocess.SubprocessError):
                return self.respond(503, False, "Check ADB TV connection")
            self.respond(200, True, result)
    return Handler

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--bind", required=True, help="Private LAN IPv4 address of this computer")
    parser.add_argument("--port", type=int, default=8766)
    parser.add_argument("--serial", help="Exact TV serial from adb devices")
    parser.add_argument("--dry-run", action="store_true", help="Test without a TV")
    args = parser.parse_args()
    try: address = ipaddress.IPv4Address(args.bind)
    except ValueError: parser.error("Use a private IPv4 address")
    allowed = any(address in ipaddress.IPv4Network(n) for n in ("10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16", "127.0.0.0/8"))
    if not allowed: parser.error("Use a private IPv4 address")
    if not args.dry_run and not args.serial: parser.error("--serial is required unless using --dry-run")
    token = secrets.token_urlsafe(24)
    remote = Remote(args.serial, args.dry_run)
    with ThreadingHTTPServer((args.bind, args.port), handler(remote, token)) as server:
        print(f"Address: {args.bind}:{args.port}\nToken: {token}", flush=True)
        print("Trusted Wi-Fi only. Ctrl+C to stop.", flush=True)
        try: server.serve_forever()
        except KeyboardInterrupt: pass

if __name__ == "__main__":
    main()
