#!/usr/bin/env python3
"""hsapporo reminder — lembretes por contagem regressiva.

Uso:
  hsapporo reminder <tempo> <mensagem…>    ex.: 25 "chá"  ·  1h30m reunião  ·  90s café
  hsapporo reminder list [--json]
  hsapporo reminder cancel <id>
  hsapporo reminder clear
  hsapporo reminder new                    abre o criador no shell

Tempo: número = minutos; ou com sufixos h/m/s (1h30m, 45s). Cada lembrete é um timer
do systemd do usuário (sobrevive ao shell reiniciar); quando vence vira notificação.
Estado: ~/.local/state/hokkaido_sapporo/reminders/<id>.json
"""
import json
import os
import re
import subprocess
import sys
import time
import uuid
from pathlib import Path

DIR = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state") / "hokkaido_sapporo" / "reminders"
ROOT = Path(__file__).resolve().parents[2]


def die(msg, code=1):
    print(f"hsapporo reminder: {msg}", file=sys.stderr)
    sys.exit(code)


def parse_duration(s):
    s = s.strip().lower()
    if re.fullmatch(r"\d+(\.\d+)?", s):
        return int(float(s) * 60)
    m = re.fullmatch(r"(?:(\d+)h)?(?:(\d+)m(?:in)?)?(?:(\d+)s)?", s)
    if not m or not any(m.groups()):
        return None
    h, mi, se = (int(x or 0) for x in m.groups())
    return h * 3600 + mi * 60 + se


def human(sec):
    sec = max(0, int(sec))
    h, r = divmod(sec, 3600)
    m, s = divmod(r, 60)
    if h:
        return f"{h}h{m:02d}"
    if m:
        return f"{m} min" + (f" {s:02d} s" if m < 5 and s else "")
    return f"{s} s"


def unit(rid):
    return f"hsapporo-reminder-{rid}"


def active(rid):
    return subprocess.run(["systemctl", "--user", "is-active", "-q", unit(rid) + ".timer"]).returncode == 0


def entries():
    out = []
    if not DIR.is_dir():
        return out
    now = time.time()
    for f in DIR.glob("*.json"):
        try:
            e = json.loads(f.read_text())
        except (OSError, ValueError):
            f.unlink(missing_ok=True)
            continue
        if e.get("due", 0) < now - 5 and not active(e["id"]):
            f.unlink(missing_ok=True)   # já venceu (a unit de disparo apaga, mas por garantia)
            continue
        e["left"] = int(e["due"] - now)
        out.append(e)
    return sorted(out, key=lambda e: e["due"])


def create(duration, message):
    secs = parse_duration(duration)
    if not secs or secs < 1:
        die(f"tempo inválido: {duration} (ex.: 25, 1h30m, 90s)", 2)
    message = message.strip() or "Lembrete"
    rid = uuid.uuid4().hex[:8]
    DIR.mkdir(parents=True, exist_ok=True)
    state = DIR / f"{rid}.json"
    fire = (f"notify-send -a Lembrete -u critical -i alarm-symbolic {sh(message)} "
            f"{sh('lembrete de ' + human(secs))}; rm -f {sh(str(state))}")
    r = subprocess.run(["systemd-run", "--user", "--quiet", f"--unit={unit(rid)}",
                        f"--on-active={secs}s", "--timer-property=AccuracySec=1s",
                        f"--description=hokkaido_sapporo: lembrete: {message[:60]}",
                        "sh", "-c", fire], capture_output=True, text=True)
    if r.returncode != 0:
        die("systemd-run falhou: " + r.stderr.strip())
    tmp = state.with_suffix(".tmp")
    tmp.write_text(json.dumps({"id": rid, "message": message, "created": time.time(),
                               "due": time.time() + secs}, ensure_ascii=False))
    os.replace(tmp, state)
    print(f"{rid}  em {human(secs)}: {message}")


def sh(s):
    return "'" + s.replace("'", "'\\''") + "'"


def cancel(rid):
    subprocess.run(["systemctl", "--user", "stop", unit(rid) + ".timer"], capture_output=True)
    (DIR / f"{rid}.json").unlink(missing_ok=True)


def main(argv):
    if not argv or argv[0] in ("help", "-h", "--help"):
        print(__doc__.strip())
        return 0
    cmd = argv[0]
    if cmd == "list":
        es = entries()
        if "--json" in argv:
            print(json.dumps(es, ensure_ascii=False))
        else:
            for e in es:
                print(f"{e['id']}  {human(e['left']):>10}  {e['message']}")
        return 0
    if cmd == "cancel":
        if len(argv) < 2:
            die("informe o id (veja: hsapporo reminder list)", 2)
        cancel(argv[1])
        return 0
    if cmd == "clear":
        for e in entries():
            cancel(e["id"])
        return 0
    if cmd == "new":
        return subprocess.run([str(ROOT / "bin" / "hsapporo"), "shell", "reminders", "create"]).returncode
    if len(argv) < 2:
        die("uso: hsapporo reminder <tempo> <mensagem>", 2)
    create(argv[0], " ".join(argv[1:]))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
