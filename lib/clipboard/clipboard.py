#!/usr/bin/env python3
"""hsapporo clipboard — histórico do clipboard para Wayland (Hyprland).

Subcomandos:
  watch                 inicia os watchers (texto + imagem) e grava no histórico
  capture <text|MIME>   chamado pelo wl-paste --watch (conteúdo no stdin)
  list [--json]         lista o histórico
  copy <n>              copia a entrada n para o clipboard
  paste <n>             copia a entrada n e cola na janela focada
  delete <n>            remove a entrada n
  clear                 apaga todo o histórico
  open <n>              abre a entrada (URL no navegador, imagem no visualizador, texto no editor)
  menu                  abre/fecha o seletor do histórico (Quickshell)

Histórico: $XDG_STATE_HOME/hokkaido_sapporo/clipboard/history.json (padrão ~/.local/state)
Só usa a biblioteca padrão do Python + wl-clipboard + wtype + hyprctl.
"""

from __future__ import annotations

import contextlib
import datetime as dt
import fcntl
import hashlib
import json
import os
import re
import shlex
import signal
import subprocess
import sys
import tempfile
import time
from pathlib import Path

STATE_HOME = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local" / "state")
STATE_DIR = STATE_HOME / "hokkaido_sapporo" / "clipboard"
HISTORY = STATE_DIR / "history.json"
IMAGES = STATE_DIR / "images"
OPEN_DIR = STATE_DIR / "open"
LOCK = STATE_DIR / ".lock"

LIMIT = int(os.environ.get("HSAPPORO_CLIPBOARD_LIMIT", "500"))
MAX_BYTES = int(os.environ.get("HSAPPORO_CLIPBOARD_MAX_BYTES", str(20 * 1024 * 1024)))
READ_TIMEOUT = 2

# Classes de janela tratadas como terminal (colam com Ctrl+Shift+V).
TERMINALS = set(
    os.environ.get(
        "HSAPPORO_TERMINALS",
        "com.mitchellh.ghostty kitty Alacritty foot org.codeberg.dnkl.foot org.wezfurlong.wezterm",
    ).split()
)

# Tipos que gerenciadores de senha usam para pedir que o conteúdo não seja guardado.
SENSITIVE_TYPES = {"x-kde-passwordManagerHint"}
IMAGE_TYPES = ["image/png", "image/jpeg", "image/webp", "image/gif", "image/bmp", "image/tiff"]
URL_RE = re.compile(r"https?://[^\s\"'<>]+")
BARE_DOMAIN_RE = re.compile(r"^\s*([A-Za-z0-9][A-Za-z0-9.-]+\.[A-Za-z]{2,})(/\S*)?\s*$")


# ---------------------------------------------------------------- utilidades

def die(msg: str, code: int = 1) -> None:
    print(f"hsapporo clipboard: {msg}", file=sys.stderr)
    sys.exit(code)


def run(cmd: list[str], *, data: bytes | None = None, timeout: float = READ_TIMEOUT) -> subprocess.CompletedProcess:
    return subprocess.run(cmd, input=data, capture_output=True, timeout=timeout, check=False)


def clipboard_types() -> set[str]:
    try:
        out = run(["wl-paste", "--list-types"]).stdout.decode(errors="replace")
    except (OSError, subprocess.TimeoutExpired):
        return set()
    return {line.strip() for line in out.splitlines() if line.strip()}


@contextlib.contextmanager
def locked():
    STATE_DIR.mkdir(parents=True, exist_ok=True)
    with open(LOCK, "w") as fh:
        fcntl.flock(fh, fcntl.LOCK_EX)
        try:
            yield
        finally:
            fcntl.flock(fh, fcntl.LOCK_UN)


def load() -> list[dict]:
    try:
        data = json.loads(HISTORY.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return []
    return [e for e in data if isinstance(e, dict) and e.get("type") in ("text", "image")] if isinstance(data, list) else []


def save(history: list[dict]) -> None:
    STATE_DIR.mkdir(parents=True, exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=STATE_DIR, prefix=".history.", suffix=".json")
    with os.fdopen(fd, "w", encoding="utf-8") as fh:
        json.dump(history, fh, ensure_ascii=False, indent=1)
        fh.write("\n")
    os.replace(tmp, HISTORY)


def entry_key(entry: dict) -> str:
    return f"image:{entry.get('path', '')}" if entry["type"] == "image" else f"text:{entry.get('text', '')}"


def prune_images(history: list[dict]) -> None:
    """Remove imagens que não são mais referenciadas pelo histórico."""
    if not IMAGES.is_dir():
        return
    used = {e.get("path") for e in history if e["type"] == "image"}
    for f in IMAGES.iterdir():
        if f.is_file() and str(f) not in used:
            with contextlib.suppress(OSError):
                f.unlink()


def add(entry: dict) -> None:
    with locked():
        key = entry_key(entry)
        history = [entry] + [e for e in load() if entry_key(e) != key]
        history = history[:LIMIT]
        save(history)
        prune_images(history)


def get(index: str) -> tuple[int, dict]:
    if not index.isdigit():
        die(f"índice inválido: {index!r}")
    i = int(index)
    history = load()
    if i >= len(history):
        die(f"entrada {i} não existe (histórico tem {len(history)})")
    return i, history[i]


def now() -> str:
    return dt.datetime.now().isoformat(timespec="seconds")


# ---------------------------------------------------------------- captura

def decode_text(raw: bytes) -> str | None:
    if raw.startswith((b"\xff\xfe", b"\xfe\xff")):
        with contextlib.suppress(UnicodeDecodeError):
            return raw.decode("utf-16")
    try:
        return raw.decode("utf-8")
    except UnicodeDecodeError:
        return raw.decode("utf-8", errors="replace")


def cmd_capture(args: list[str]) -> None:
    kind = args[0] if args else ""
    # wl-paste --watch informa o estado em CLIPBOARD_STATE: data | nil | clear | sensitive
    state = os.environ.get("CLIPBOARD_STATE", "data")
    if state in ("nil", "clear", "sensitive"):
        return

    raw = sys.stdin.buffer.read(MAX_BYTES + 1)
    if not raw or len(raw) > MAX_BYTES:
        return

    types = clipboard_types()
    if types & SENSITIVE_TYPES:
        return

    if kind == "text":
        # Se o clipboard também oferece imagem, o watcher de imagem guarda a cópia.
        if any(t in types for t in IMAGE_TYPES):
            return
        text = decode_text(raw)
        if text is None or not text.strip():
            return
        add({"type": "text", "text": text, "time": now()})
    elif kind.startswith("image/"):
        ext = {"image/jpeg": "jpg", "image/svg+xml": "svg"}.get(kind, kind.split("/", 1)[1])
        IMAGES.mkdir(parents=True, exist_ok=True)
        digest = hashlib.sha256(raw).hexdigest()
        path = IMAGES / f"{digest}.{ext}"
        if not path.exists():
            fd, tmp = tempfile.mkstemp(dir=IMAGES, prefix=".img.")
            with os.fdopen(fd, "wb") as fh:
                fh.write(raw)
            os.replace(tmp, path)
        add({"type": "image", "mime": kind, "path": str(path), "time": now()})


def cmd_watch(_: list[str]) -> None:
    me = [sys.executable, "-I", os.path.abspath(__file__), "capture"]
    procs = [
        subprocess.Popen(["wl-paste", "--type", "text", "--watch", *me, "text"]),
        subprocess.Popen(["wl-paste", "--type", "image/png", "--watch", *me, "image/png"]),
    ]

    def stop(*_):
        for p in procs:
            with contextlib.suppress(OSError):
                p.terminate()
        sys.exit(0)

    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGINT, stop)
    signal.signal(signal.SIGHUP, stop)

    # Se um watcher morrer (ex.: compositor reiniciou), encerra tudo com erro
    # para quem supervisiona (Hyprland/systemd) poder reiniciar.
    while True:
        for p in procs:
            if p.poll() is not None:
                stop_code = p.returncode or 1
                for q in procs:
                    if q is not p:
                        with contextlib.suppress(OSError):
                            q.terminate()
                sys.exit(stop_code)
        time.sleep(1)


# ---------------------------------------------------------------- ações

def copy_entry(entry: dict) -> None:
    if entry["type"] == "text":
        run(["wl-copy"], data=entry["text"].encode("utf-8"))
    else:
        path = Path(entry["path"])
        if not path.is_file():
            die(f"imagem não encontrada: {path}")
        run(["wl-copy", "--type", entry.get("mime", "image/png")], data=path.read_bytes())


def active_is_terminal() -> bool:
    try:
        info = json.loads(run(["hyprctl", "-j", "activewindow"]).stdout or b"{}")
    except (OSError, ValueError, subprocess.TimeoutExpired):
        return False
    return info.get("class") in TERMINALS


def paste_shortcut() -> None:
    # Terminais colam o clipboard com Ctrl+Shift+V (Shift+Insert cola a seleção
    # primária no Ghostty/Kitty); o resto com Ctrl+V.
    if active_is_terminal():
        run(["wtype", "-M", "ctrl", "-M", "shift", "-k", "v", "-m", "shift", "-m", "ctrl"])
    else:
        run(["wtype", "-M", "ctrl", "-k", "v", "-m", "ctrl"])


def cmd_copy(args: list[str]) -> None:
    _, entry = get(args[0] if args else "")
    copy_entry(entry)


def cmd_paste(args: list[str]) -> None:
    _, entry = get(args[0] if args else "")
    copy_entry(entry)
    time.sleep(float(os.environ.get("HSAPPORO_PASTE_DELAY", "0.2")))  # dá tempo do seletor fechar
    paste_shortcut()


def cmd_delete(args: list[str]) -> None:
    with locked():
        i, _ = get(args[0] if args else "")
        history = load()
        del history[i]
        save(history)
        prune_images(history)


def cmd_clear(_: list[str]) -> None:
    with locked():
        save([])
        prune_images([])


def cmd_open(args: list[str]) -> None:
    _, entry = get(args[0] if args else "")
    if entry["type"] == "image":
        subprocess.Popen(["xdg-open", entry["path"]], start_new_session=True)
        return
    text = entry["text"]
    m = URL_RE.search(text)
    url = m.group(0) if m else None
    if not url and (b := BARE_DOMAIN_RE.match(text)):
        url = f"https://{b.group(1)}{b.group(2) or ''}"
    if url:
        subprocess.Popen(["xdg-open", url], start_new_session=True)
        return
    OPEN_DIR.mkdir(parents=True, exist_ok=True)
    fd, path = tempfile.mkstemp(dir=OPEN_DIR, prefix="clipboard.", suffix=".txt")
    with os.fdopen(fd, "w", encoding="utf-8") as fh:
        fh.write(text)
    terminal = shlex.split(os.environ.get("HSAPPORO_TERMINAL", "ghostty -e"))
    editor = shlex.split(os.environ.get("EDITOR", "nvim"))
    subprocess.Popen([*terminal, *editor, path], start_new_session=True)


def preview(entry: dict, width: int = 70) -> str:
    if entry["type"] == "image":
        return f"[imagem {entry.get('mime', '')}] {Path(entry['path']).name}"
    line = " ".join(entry["text"].split())
    return line if len(line) <= width else line[: width - 1] + "…"


def cmd_list(args: list[str]) -> None:
    history = load()
    if "--json" in args:
        json.dump(history, sys.stdout, ensure_ascii=False)
        print()
        return
    for i, e in enumerate(history):
        print(f"{i:>4}  {e.get('time', ''):19}  {preview(e)}")


def cmd_menu(_: list[str]) -> None:
    """Abre o seletor no shell (plugin clipboard) pelo `hsapporo shell`."""
    hsapporo = str(Path(__file__).resolve().parents[2] / "bin" / "hsapporo")
    try:
        r = subprocess.run([hsapporo, "shell", "clipboard", "toggle"], capture_output=True, text=True, timeout=10)
    except (OSError, subprocess.TimeoutExpired) as exc:
        die(f"não consegui abrir o seletor: {exc}")
    if r.returncode == 3:
        die("o shell não está rodando (hsapporo shell start)")
    if r.returncode != 0:
        die((r.stderr or r.stdout).strip() or "o shell não respondeu (o plugin clipboard está ligado?)")


COMMANDS = {
    "watch": cmd_watch,
    "capture": cmd_capture,
    "list": cmd_list,
    "copy": cmd_copy,
    "paste": cmd_paste,
    "delete": cmd_delete,
    "clear": cmd_clear,
    "open": cmd_open,
    "menu": cmd_menu,
}


def main(argv: list[str]) -> None:
    if not argv or argv[0] in ("-h", "--help", "help"):
        print(__doc__.strip())
        return
    fn = COMMANDS.get(argv[0])
    if not fn:
        die(f"subcomando desconhecido: {argv[0]} (veja: hsapporo clipboard help)")
    fn(argv[1:])


if __name__ == "__main__":
    main(sys.argv[1:])
