#!/usr/bin/env python3
"""hsapporo keybinds — seletor dos atalhos do Hyprland no walker (SUPER+?).

Uso:
  hsapporo keybinds menu      escolher um atalho no walker e executá-lo
  hsapporo keybinds list      lista no terminal

Os atalhos vêm do registro de ~/.config/hypr/conf/keybinds.lua (carregado antes dos binds),
que guarda tecla, ação e descrição de cada hl.bind; a ação escolhida é executada com
`hyprctl eval 'hsapporo_run_bind(N)'`.
"""
import os
import subprocess
import sys
import tempfile
import time

SKIP_KEYS = ("mouse:", "mouse_up", "mouse_down")
PRETTY = {"SUPER": "󰖳", "CTRL": "Ctrl", "SHIFT": "Shift", "ALT": "Alt", "slash": "/", "comma": ",",
          "RETURN": "Enter", "ESCAPE": "Esc", "SPACE": "Espaço", "BackSpace": "Backspace", "TAB": "Tab"}


def die(msg, code=1):
    print(f"hsapporo keybinds: {msg}", file=sys.stderr)
    sys.exit(code)


def load():
    fd, path = tempfile.mkstemp(prefix="hsapporo-binds-", suffix=".tsv")
    os.close(fd)
    try:
        r = subprocess.run(["hyprctl", "eval", f'if hsapporo_dump_binds then hsapporo_dump_binds("{path}") end'],
                           capture_output=True, text=True)
        rows = []
        with open(path) as f:
            for line in f:
                p = line.rstrip("\n").split("\t")
                if len(p) >= 5:
                    rows.append({"i": int(p[0]), "keys": p[1], "desc": p[2], "kind": p[3], "file": p[4]})
    finally:
        os.unlink(path)
    if not rows:
        die("nenhum atalho registrado — falta require(\"conf.keybinds\") antes de require(\"conf.binds\") no hyprland.lua?")
    return [r for r in rows if not any(s in r["keys"] for s in SKIP_KEYS)]


def pretty(keys):
    parts = [p.strip() for p in keys.split("+")]
    return " + ".join(PRETTY.get(p, p.upper() if len(p) == 1 else p) for p in parts)


def label(r, width):
    desc = " ".join((r["desc"] or r["kind"]).split())
    if len(desc) > 80:
        desc = desc[:79] + "…"
    # a fonte do walker não é monoespaçada: separador em vez de colunas
    return f"{pretty(r['keys'])}  →  {desc}"


def main(argv):
    cmd = argv[0] if argv else "menu"
    if cmd in ("help", "-h", "--help"):
        print(__doc__.strip())
        return 0
    rows = load()
    width = max(len(pretty(r["keys"])) for r in rows)
    lines = [label(r, width) for r in rows]
    if cmd == "list":
        print("\n".join(lines))
        return 0
    if cmd != "menu":
        die(f"comando desconhecido: {cmd}", 2)
    r = subprocess.run(["walker", "--dmenu", "--index", "--placeholder", f"Atalhos ({len(rows)}) — Enter executa"],
                       input="\n".join(lines) + "\n", capture_output=True, text=True)
    out = r.stdout.strip()
    if r.returncode != 0 or not out.isdigit() or not 0 <= int(out) < len(rows):
        return 0
    time.sleep(0.15)   # deixa o walker fechar e o foco voltar para a janela de antes
    subprocess.run(["hyprctl", "eval", f"hsapporo_run_bind({rows[int(out)]['i']})"], capture_output=True)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
