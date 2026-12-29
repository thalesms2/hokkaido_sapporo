#!/usr/bin/env python3
"""hsapporo theme from-image — gera um colors.toml a partir de uma imagem (via matugen).

Uso: from_image.py <imagem> [--name N] [--mode dark|light|auto] [--type esquema]
                   [--index 0-4] [--stdout] [--force]

• As cores de superfície/texto/destaque vêm do esquema Material que o matugen
  extrai da imagem.
• As cores ANSI (red, green…) não existem no Material: partem de matizes fixos,
  "harmonizados" (puxados até 15° em direção à cor da imagem), com
  saturação/luminosidade ajustadas ao modo claro/escuro.
• Grava em ~/.config/hokkaido_sapporo/themes/<nome>/colors.toml (temas do usuário).
"""
import argparse
import colorsys
import json
import os
import re
import shutil
import subprocess
import sys

SCHEMES = ["content", "expressive", "fidelity", "fruit-salad", "monochrome",
           "neutral", "rainbow", "tonal-spot", "vibrant"]

# matiz base (graus) de cada cor ANSI
HUES = {"red": 355, "orange": 25, "yellow": 48, "green": 115, "cyan": 180,
        "blue": 215, "magenta": 290, "brown": 18}


def die(msg):
    print(f"hsapporo theme from-image: {msg}", file=sys.stderr)
    sys.exit(1)


def to_rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def to_hex(rgb):
    return "#" + "".join(f"{round(max(0, min(1, c)) * 255):02x}" for c in rgb)


def mix(a, b, t):
    ra, rb = to_rgb(a), to_rgb(b)
    return to_hex(tuple(x * (1 - t) + y * t for x, y in zip(ra, rb)))


def hue_of(h):
    return colorsys.rgb_to_hls(*to_rgb(h))[0] * 360


def harmonize(base, source, max_shift=15.0):
    diff = ((source - base + 180) % 360) - 180
    shift = max(-max_shift, min(max_shift, diff * 0.5))
    return (base + shift) % 360


def ansi(hue, light, sat):
    return to_hex(colorsys.hls_to_rgb(hue / 360, light, sat))


def run_matugen(image, mode, scheme, index):
    cmd = ["matugen", "image", image, "--dry-run", "-q", "-j", "hex",
           "-m", "smart" if mode == "auto" else mode,
           "-t", f"scheme-{scheme}", "--source-color-index", str(index)]
    try:
        out = subprocess.run(cmd, capture_output=True, text=True, check=True).stdout
    except subprocess.CalledProcessError as e:
        die("matugen falhou:\n" + (e.stderr or e.stdout).strip())
    return json.loads(out)


def build(data, image, name):
    dark = data.get("is_dark_mode", data.get("mode") != "light")
    which = "dark" if dark else "light"
    c = {k: v[which]["color"] for k, v in data["colors"].items()}
    src = hue_of(c["source_color"])

    p = {"mode": which}
    p["accent"] = c["primary"]
    p["selection"] = c["surface_container_highest"]
    p["muted"] = c["outline_variant"]
    p["background"] = c["surface"]
    p["foreground"] = c["on_surface"]
    p["dark_foreground"] = c["outline"]
    if dark:
        p["dark_background"] = mix(c["surface"], c["surface_container_lowest"], 0.5)
        p["darker_background"] = c["surface_container_lowest"]
        p["lighter_background"] = c["surface_container_high"]
        p["light_foreground"] = mix(c["on_surface"], "#ffffff", 0.3)
        p["bright_foreground"] = mix(c["on_surface"], "#ffffff", 0.6)
        normal, bright, sat, bsat = 0.68, 0.76, 0.62, 0.75
    else:
        p["dark_background"] = c["surface_container"]
        p["darker_background"] = c["surface_container_high"]
        p["lighter_background"] = c["surface_container_low"]
        p["light_foreground"] = c["on_surface_variant"]
        p["bright_foreground"] = c["on_surface"]
        normal, bright, sat, bsat = 0.42, 0.36, 0.70, 0.78

    for k, h in HUES.items():
        hh = harmonize(h, src)
        if k == "brown":
            p[k] = ansi(hh, 0.32 if dark else 0.28, 0.38)
            continue
        p[k] = ansi(hh, normal, sat)
        if k not in ("orange",):
            p["bright_" + k] = ansi(hh, bright, bsat)

    p["icon_mark"] = c["tertiary"]

    order = ["mode", None, "accent", "selection", "muted", None,
             "background", "dark_background", "darker_background", "lighter_background", None,
             "foreground", "dark_foreground", "light_foreground", "bright_foreground", None,
             "red", "yellow", "orange", "green", "cyan", "blue", "magenta", "brown", None,
             "bright_red", "bright_yellow", "bright_green", "bright_cyan", "bright_blue",
             "bright_magenta", None, "icon_mark"]
    lines = [f"# tema gerado por `hsapporo theme from-image` — {name}",
             f"# imagem: {image}",
             f"# cor de origem: {c['source_color']}", ""]
    for k in order:
        lines.append("" if k is None else f'{k} = "{p[k]}"')
    return "\n".join(lines) + "\n"


def main():
    ap = argparse.ArgumentParser(prog="hsapporo theme from-image", add_help=True)
    ap.add_argument("image")
    ap.add_argument("--name")
    ap.add_argument("--mode", choices=["dark", "light", "auto"], default="dark")
    ap.add_argument("--type", dest="scheme", choices=SCHEMES, default="tonal-spot")
    ap.add_argument("--index", type=int, default=0, choices=range(5), metavar="0-4")
    ap.add_argument("--stdout", action="store_true", help="só imprime, não grava")
    ap.add_argument("--force", action="store_true", help="sobrescreve tema existente")
    a = ap.parse_args()

    if not shutil.which("matugen"):
        die("matugen não encontrado (yay -S matugen-bin)")
    image = os.path.abspath(os.path.expanduser(a.image))
    if not os.path.isfile(image):
        die(f"imagem não encontrada: {a.image}")
    name = a.name or re.sub(r"[^a-z0-9-]+", "-", os.path.splitext(os.path.basename(image))[0].lower()).strip("-")
    if not re.fullmatch(r"[a-z0-9][a-z0-9_-]*", name or ""):
        die(f"nome de tema inválido: {name!r} (use letras minúsculas, números, - e _)")

    toml = build(run_matugen(image, a.mode, a.scheme, a.index), image, name)
    if a.stdout:
        sys.stdout.write(toml)
        return

    cfg = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")
    dest_dir = os.path.join(cfg, "hokkaido_sapporo", "themes", name)
    dest = os.path.join(dest_dir, "colors.toml")
    if os.path.exists(dest) and not a.force:
        die(f"o tema '{name}' já existe ({dest}); use --force ou --name")
    os.makedirs(dest_dir, exist_ok=True)
    tmp = dest + ".tmp"
    with open(tmp, "w") as f:
        f.write(toml)
    os.replace(tmp, dest)
    print(name)
    print(f"tema '{name}' criado em {dest}  →  aplicar: hsapporo theme set {name}", file=sys.stderr)


if __name__ == "__main__":
    main()
