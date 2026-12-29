#!/usr/bin/env python3
"""hsapporo wallpaper — wallpaper híbrido (Wallpaper Engine ou shell).

Uso:
  hsapporo wallpaper current [--json]          modo e wallpaper(s) atuais
  hsapporo wallpaper mode [engine|shell]       mostra ou troca o modo
  hsapporo wallpaper toggle                    alterna engine ↔ shell
  hsapporo wallpaper list [--json] [--mode M]  wallpapers disponíveis no modo atual (ou M)
  hsapporo wallpaper set <id|imagem> [--monitor NOME]
  hsapporo wallpaper pick                      abre o seletor no shell

Config: ~/.config/hokkaido_sapporo/wallpaper.toml (lida também pelo wallpaperengine-daemon)
  mode = "engine"                 # "engine" | "shell"
  id = "1807555128"               # engine: todos os monitores
  [monitors]                      # engine: por monitor
  "DP-2" = "…"
  [shell]
  dir = "~/Imagens/wallpapers"    # onde procurar imagens
  image = "/caminho/imagem.jpg"   # shell: todos os monitores
  [shell.monitors]
  "DP-2" = "/caminho/outra.png"
"""
import json
import os
import re
import subprocess
import sys
import tomllib
from pathlib import Path

HOME = Path.home()
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or HOME / ".config") / "hokkaido_sapporo" / "wallpaper.toml"
WORKSHOP = HOME / ".local/share/Steam/steamapps/workshop/content/431960"
DEFAULT_ID = "1807555128"
IMAGE_EXT = {".jpg", ".jpeg", ".png", ".webp", ".gif", ".bmp", ".jxl", ".avif"}
VIDEO_EXT = {".mp4", ".webm", ".mkv", ".mov"}


def die(msg, code=1):
    print(f"hsapporo wallpaper: {msg}", file=sys.stderr)
    sys.exit(code)


def load():
    try:
        return tomllib.loads(CONFIG.read_text())
    except FileNotFoundError:
        return {}
    except tomllib.TOMLDecodeError as e:
        die(f"{CONFIG} inválido: {e}")


def q(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return str(v)
    if isinstance(v, list):
        return "[" + ", ".join(q(x) for x in v) + "]"
    return json.dumps(str(v), ensure_ascii=False)


def key(k):
    return k if re.fullmatch(r"[A-Za-z0-9_-]+", k) else json.dumps(k)


def dump(d, prefix=""):
    """TOML simples: valores, listas e tabelas aninhadas (o que este arquivo usa)."""
    out, tables = [], []
    for k, v in d.items():
        (tables if isinstance(v, dict) else out).append((k, v))
    lines = [f"{key(k)} = {q(v)}" for k, v in out]
    for k, v in tables:
        name = f"{prefix}.{key(k)}" if prefix else key(k)
        body = dump(v, name)
        if lines or prefix:
            lines.append("")
        lines.append(f"[{name}]")
        lines.extend(body)
    return lines


def save(cfg):
    CONFIG.parent.mkdir(parents=True, exist_ok=True)
    tmp = CONFIG.with_suffix(".toml.tmp")
    tmp.write_text("# wallpaper do hokkaido_sapporo — editado por `hsapporo wallpaper` e pelo wallpaperengine-daemon\n"
                   + "\n".join(dump(cfg)) + "\n")
    os.replace(tmp, CONFIG)


def mode_of(cfg):
    return "shell" if cfg.get("mode") == "shell" else "engine"


def workshop(cfg):
    w = cfg.get("workshop")
    return Path(os.path.expanduser(w)) if w else WORKSHOP


def shell_dir(cfg):
    d = cfg.get("shell", {}).get("dir")
    if d:
        return Path(os.path.expanduser(d))
    pics = subprocess.run(["xdg-user-dir", "PICTURES"], capture_output=True, text=True).stdout.strip() or str(HOME / "Imagens")
    return Path(pics) / "wallpapers"


def engine_items(cfg):
    items = []
    root = workshop(cfg)
    if not root.is_dir():
        return items
    for d in root.iterdir():
        try:
            p = json.loads((d / "project.json").read_text())
        except (OSError, ValueError):
            continue
        prev = d / p["preview"] if p.get("preview") else None
        items.append({"id": d.name, "title": p.get("title") or d.name, "type": (p.get("type") or "").lower(),
                      "preview": str(prev) if prev and prev.exists() else None, "path": str(d)})
    return sorted(items, key=lambda i: i["title"].lower())


def shell_items(cfg):
    root = shell_dir(cfg)
    if not root.is_dir():
        return []
    files = [f for f in sorted(root.rglob("*")) if f.suffix.lower() in IMAGE_EXT | VIDEO_EXT and f.is_file()]
    return [{"id": str(f), "title": f.stem, "type": "video" if f.suffix.lower() in VIDEO_EXT else "image",
             "preview": str(f) if f.suffix.lower() in IMAGE_EXT else None, "path": str(f)} for f in files]


def current(cfg):
    m = mode_of(cfg)
    eng_id = str(cfg.get("id") or DEFAULT_ID)
    eng_prev = None
    for i in engine_items(cfg):
        if i["id"] == eng_id:
            eng_prev = i["preview"]
    sh = cfg.get("shell", {})
    return {"mode": m, "engine": {"id": eng_id, "monitors": cfg.get("monitors", {}), "preview": eng_prev},
            "shell": {"image": sh.get("image", ""), "monitors": sh.get("monitors", {}), "dir": str(shell_dir(cfg))}}


def notify_shell():
    hs = Path(__file__).resolve().parents[2] / "bin" / "hsapporo"
    subprocess.run([str(hs), "shell", "wallpaper", "reload"], capture_output=True)


def main(argv):
    if not argv or argv[0] in ("help", "-h", "--help"):
        print(__doc__.strip())
        return 0
    cmd, args = argv[0], argv[1:]
    cfg = load()

    if cmd == "current":
        c = current(cfg)
        if "--json" in args:
            print(json.dumps(c, ensure_ascii=False))
        else:
            print(f"modo\t{c['mode']}")
            print(f"engine\t{c['engine']['id']}" + "".join(f"\n  {k}\t{v}" for k, v in c["engine"]["monitors"].items()))
            print(f"shell\t{c['shell']['image'] or '—'}" + "".join(f"\n  {k}\t{v}" for k, v in c["shell"]["monitors"].items()))
        return 0

    if cmd in ("mode", "toggle"):
        if cmd == "mode" and not args:
            print(mode_of(cfg))
            return 0
        new = ("shell" if mode_of(cfg) == "engine" else "engine") if cmd == "toggle" else args[0]
        if new not in ("engine", "shell"):
            die("modo deve ser engine ou shell")
        cfg = {"mode": new, **{k: v for k, v in cfg.items() if k != "mode"}}
        save(cfg)
        notify_shell()
        print(new)
        return 0

    if cmd == "list":
        m = args[args.index("--mode") + 1] if "--mode" in args else mode_of(cfg)
        items = engine_items(cfg) if m == "engine" else shell_items(cfg)
        if "--json" in args:
            print(json.dumps(items, ensure_ascii=False))
        else:
            for i in items:
                print(f"{i['id'] if m == 'engine' else Path(i['id']).name:<14} {i['type']:<6} {i['title']}")
        return 0

    if cmd == "set":
        if not args:
            die("informe o id (engine) ou a imagem (shell)", 2)
        target, monitor = args[0], None
        if "--monitor" in args:
            monitor = args[args.index("--monitor") + 1]
        is_file = os.path.isfile(os.path.expanduser(target))
        if is_file:   # imagem/vídeo → modo shell
            path = str(Path(os.path.expanduser(target)).resolve())
            sh = dict(cfg.get("shell", {}))
            if monitor:
                sh["monitors"] = {**sh.get("monitors", {}), monitor: path}
            else:
                sh["image"] = path
                sh.pop("monitors", None)
            cfg["shell"] = sh
        else:         # id do workshop → modo engine
            if not (workshop(cfg) / target / "project.json").exists():
                die(f"wallpaper não encontrado: {target} (veja: hsapporo wallpaper list --mode engine)")
            if monitor:
                cfg["monitors"] = {**cfg.get("monitors", {}), monitor: target}
            else:
                cfg["id"] = target
                cfg.pop("monitors", None)
        save(cfg)
        notify_shell()
        return 0

    if cmd == "pick":
        hs = Path(__file__).resolve().parents[2] / "bin" / "hsapporo"
        return subprocess.run([str(hs), "shell", "wallpaper", "pick"]).returncode

    die(f"comando desconhecido: {cmd} (veja: hsapporo wallpaper help)", 2)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
