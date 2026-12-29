#!/usr/bin/env python3
"""hsapporo notifications — notificações do shell.

Uso:
  hsapporo notifications menu        navegar no walker (SUPER+CTRL+N): escolher → ações
  hsapporo notifications list [--json]
  hsapporo notifications clear | restore | dnd

No menu: a primeira lista mostra as notificações (mais nova primeiro); ao escolher uma,
um segundo menu oferece abrir, os botões da notificação, copiar código e dispensar.
"""
import json
import subprocess
import sys
import time
from pathlib import Path

HS = str(Path(__file__).resolve().parents[2] / "bin" / "hsapporo")


def die(msg, code=1):
    print(f"hsapporo notifications: {msg}", file=sys.stderr)
    sys.exit(code)


def shell(*args):
    r = subprocess.run([HS, "shell", "notifications", *args], capture_output=True, text=True)
    if r.returncode == 3:
        die("o shell não está rodando (hsapporo shell start)", 3)
    if r.returncode != 0:
        die((r.stderr or r.stdout).strip() or "o shell não respondeu")
    return r.stdout.strip()


def walker(lines, placeholder):
    """Mostra as linhas no walker (dmenu) e devolve o índice escolhido (ou None)."""
    r = subprocess.run(["walker", "--dmenu", "--index", "--placeholder", placeholder],
                       input="\n".join(lines) + "\n", capture_output=True, text=True)
    out = r.stdout.strip()
    if r.returncode != 0 or not out.lstrip("-").isdigit():
        return None
    i = int(out)
    return i if 0 <= i < len(lines) else None


def one_line(s, n):
    s = " ".join(s.split())
    return s if len(s) <= n else s[: n - 1] + "…"


def ago(t):
    if not t:
        return ""
    s = int(time.time() - t / 1000)
    if s < 60:
        return "agora"
    if s < 3600:
        return f"{s // 60} min"
    return f"{s // 3600} h"


def label(n):
    mark = "󰀦 " if n["critical"] else ""
    head = f"{mark}{n['app'] or 'Notificação'} · {n['summary']}"
    body = f" — {one_line(n['body'], 70)}" if n["body"] else ""
    when = ago(n["time"])
    return one_line(head + body, 110) + (f"   ({when})" if when else "")


def menu():
    items = json.loads(shell("list") or "[]")
    if not items:
        subprocess.run(["walker", "--dmenu", "--placeholder", "Nenhuma notificação"],
                       input="Nenhuma notificação\n", capture_output=True, text=True)
        return 0
    lines = [label(n) for n in items] + ["󰎟  Limpar todas"]
    i = walker(lines, f"Notificações ({len(items)})")
    if i is None:
        return 0
    if i == len(items):
        shell("clear")
        return 0
    n = items[i]
    acts = []
    default = next((a for a in n["actions"] if a["id"] == "default"), None)
    acts.append(("default", "󰏌  Abrir" + (f" ({default['text']})" if default and default["text"] else "")))
    for a in n["actions"]:
        if a["id"] != "default":
            acts.append((a["id"], f"󰘍  {a['text']}"))
    if n["code"]:
        acts.append(("code", f"󰆏  Copiar código {n['code']}"))
    acts.append(("focus", "󰖯  Ir para a janela do app"))
    acts.append(("dismiss", "󰅖  Dispensar"))
    j = walker([t for _, t in acts], one_line(f"{n['app']}: {n['summary']}", 60))
    if j is None:
        return 0
    shell("act", str(n["id"]), acts[j][0])
    return 0


def main(argv):
    if not argv or argv[0] in ("help", "-h", "--help"):
        print(__doc__.strip())
        return 0
    cmd = argv[0]
    if cmd == "menu":
        return menu()
    if cmd == "list":
        items = json.loads(shell("list") or "[]")
        if "--json" in argv:
            print(json.dumps(items, ensure_ascii=False))
        else:
            for n in items:
                print(label(n))
        return 0
    if cmd in ("clear", "restore"):
        shell(cmd)
        return 0
    if cmd == "dnd":
        print(subprocess.run([HS, "toggle", "dnd"], capture_output=True, text=True).stdout.strip())
        return 0
    die(f"comando desconhecido: {cmd}", 2)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
