#!/usr/bin/env python3
"""hsapporo shell — fala com o shell hokkaido_sapporo pelo socket de IPC.

Uso: hsapporo shell <alvo> <método> [args...]
     hsapporo shell start|stop|restart|status|log   (serviço systemd de usuário)

Sem socket (shell antigo ou fora do ar) cai para `qs -c hokkaido_sapporo ipc call`.
Saída: o retorno do método; código 1 em erro, 3 se o shell não está rodando.
"""
import os
import shutil
import socket
import subprocess
import sys

UNIT = "hokkaido_sapporo-shell.service"
CONFIG = "hokkaido_sapporo"


def sock_path():
    run = os.environ.get("XDG_RUNTIME_DIR") or "/tmp"
    return os.path.join(run, "hokkaido_sapporo", f"shell-{os.environ.get('WAYLAND_DISPLAY') or 'wayland'}.sock")


def call_socket(fields):
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(5)
    s.connect(sock_path())
    s.sendall(("\x1f".join(fields) + "\x1e").encode())
    buf = b""
    while not buf.endswith(b"\x1e"):
        chunk = s.recv(65536)
        if not chunk:
            break
        buf += chunk
    s.close()
    status, _, rest = buf.decode(errors="replace").rstrip("\x1e").partition("\x1f")
    return status, rest


def call_qs(fields):
    if not shutil.which("qs"):
        return None
    p = subprocess.run(["qs", "-c", CONFIG, "ipc", "call", "--", *fields], capture_output=True, text=True)
    out = (p.stdout + p.stderr).strip()
    if p.returncode != 0 and not out:
        return None
    if p.returncode != 0 or out.startswith(("Target not found", "Function not found", "No running instances")):
        return ("ERR", out)
    return ("OK", p.stdout.rstrip("\n"))


def service(action):
    if action == "log":
        os.execvp("journalctl", ["journalctl", "--user", "-u", UNIT, "-f", "-n", "50"])
    args = ["systemctl", "--user", action, UNIT]
    if action == "status":
        args.insert(2, "--no-pager")
    sys.exit(subprocess.run(args).returncode)


def main(argv):
    if not argv or argv[0] in ("help", "-h", "--help"):
        print(__doc__.strip())
        return 0
    if len(argv) == 1 and argv[0] in ("start", "stop", "restart", "status", "log"):
        service(argv[0])
    if len(argv) < 2:
        print("hsapporo shell: informe <alvo> <método> (ex.: hsapporo shell shell ping)", file=sys.stderr)
        return 1
    try:
        status, out = call_socket(argv)
    except (FileNotFoundError, ConnectionRefusedError, socket.timeout, OSError):
        r = call_qs(argv)
        if r is None or r[1].startswith("No running instances"):
            print("hsapporo shell: o shell não está rodando (hsapporo shell start, ou qs -c hokkaido_sapporo)", file=sys.stderr)
            return 3
        status, out = r
    if status == "OK":
        if out:
            print(out)
        return 0
    print(f"hsapporo shell: {out}", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
