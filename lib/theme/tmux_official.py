#!/usr/bin/env python3
"""hsapporo theme tmux-official — usa a barra OFICIAL de tmux de cada tema quando ela existe.

Uso: hsapporo theme tmux-official [--list] [--dry-run]

Grava <pasta do tema>/tmux.conf (o motor usa esse arquivo no lugar do template genérico):
  • tema com arquivo oficial pronto (extras dos plugins do Neovim: tokyonight, nightfox,
    onedarkpro, cyberdream, teide, nightfly, moonfly) → o conteúdo é COPIADO para o tema;
  • rose-pine → roda o plugin rose-pine/tmux (vendor/tmux/rose-pine) com a variante certa;
  • catppuccin-* → roda o seu catppuccin-tmux (~/.config/tmux/plugins) com o sabor certo.
Todo arquivo começa limpando as opções de barra de outro tema (bloco de reset).
Só sobrescreve tmux.conf que ele mesmo gerou (cabeçalho "tmux-official").
"""
import os
import sys
from pathlib import Path

HOME = Path.home()
ROOT = Path(__file__).resolve().parents[2]                   # ~/.local/share/hokkaido_sapporo
USER_THEMES = Path(os.environ.get("XDG_CONFIG_HOME") or HOME / ".config") / "hokkaido_sapporo" / "themes"
THEMIFY = HOME / ".local/share/nvim/themify/colorschemes"
ROSE_PINE = ROOT / "vendor/tmux/rose-pine/rose-pine.tmux"
CATPPUCCIN = HOME / ".config/tmux/plugins/catppuccin-tmux/catppuccin.tmux"
MARK = "# gerado por `hsapporo theme tmux-official`"

# opções que qualquer barra de tema pode ter mudado — limpas antes de aplicar outra
RESET = """status-style status-bg status-fg status-justify status-left status-left-length status-right
status-right-length window-status-format window-status-current-format window-status-separator
window-status-style window-status-current-style window-status-activity-style window-status-bell-style
pane-border-style pane-active-border-style message-style message-command-style mode-style
clock-mode-colour display-panes-colour display-panes-active-colour popup-style popup-border-style""".split()

# tema → arquivo oficial dentro do plugin do Neovim (copiado)
EXTRAS = {
    "tokyonight-night": "folke-tokyonight.nvim/extras/tmux/tokyonight_night.tmux",
    "tokyonight-storm": "folke-tokyonight.nvim/extras/tmux/tokyonight_storm.tmux",
    "tokyonight-moon": "folke-tokyonight.nvim/extras/tmux/tokyonight_moon.tmux",
    "tokyonight-day": "folke-tokyonight.nvim/extras/tmux/tokyonight_day.tmux",
    "tokyo-night": "folke-tokyonight.nvim/extras/tmux/tokyonight_night.tmux",   # embutido
    "onedark": "olimorris-onedarkpro.nvim/extras/tmux/onedarkpro_onedark.tmux",
    "onedark-dark": "olimorris-onedarkpro.nvim/extras/tmux/onedarkpro_onedark_dark.tmux",
    "onedark-vivid": "olimorris-onedarkpro.nvim/extras/tmux/onedarkpro_onedark_vivid.tmux",
    "onelight": "olimorris-onedarkpro.nvim/extras/tmux/onedarkpro_onelight.tmux",
    "vaporwave": "olimorris-onedarkpro.nvim/extras/tmux/onedarkpro_vaporwave.tmux",
    "cyberdream": "scottmckendry-cyberdream.nvim/extras/tmux/cyberdream.conf",
    "cyberdream-light": "scottmckendry-cyberdream.nvim/extras/tmux/cyberdream-light.conf",
    "cyberdream-muted": "scottmckendry-cyberdream.nvim/extras/tmux/cyberdream-muted.conf",
    "teide-dark": "serhez-teide.nvim/extras/tmux/teide_dark.tmux",
    "teide-darker": "serhez-teide.nvim/extras/tmux/teide_darker.tmux",
    "teide-dimmed": "serhez-teide.nvim/extras/tmux/teide_dimmed.tmux",
    "teide-light": "serhez-teide.nvim/extras/tmux/teide_light.tmux",
    "nightfly": "bluz71-vim-nightfly-colors/extras/nightfly.tmux",
    "moonfly": "bluz71-vim-moonfly-colors/extras/moonfly.tmux",
}
for fox in ("carbonfox", "dawnfox", "dayfox", "duskfox", "nightfox", "nordfox", "terafox"):
    EXTRAS[fox] = f"EdenEast-nightfox.nvim/extra/{fox}/{fox}.tmux"

# tema → plugin com script (opções antes do run-shell)
PLUGINS = {
    "rose-pine": (ROSE_PINE, "@rose_pine_variant", "dawn"),       # embutido rose-pine é o claro (dawn)
    "rose-pine-main": (ROSE_PINE, "@rose_pine_variant", "main"),
    "rose-pine-moon": (ROSE_PINE, "@rose_pine_variant", "moon"),
    "catppuccin": (CATPPUCCIN, "@catppuccin_flavour", "macchiato"),  # o seu, como antes
    "catppuccin-mocha": (CATPPUCCIN, "@catppuccin_flavour", "mocha"),
    "catppuccin-macchiato": (CATPPUCCIN, "@catppuccin_flavour", "macchiato"),
    "catppuccin-frappe": (CATPPUCCIN, "@catppuccin_flavour", "frappe"),
    "catppuccin-latte-nvim": (CATPPUCCIN, "@catppuccin_flavour", "latte"),
    "catppuccin-latte": (CATPPUCCIN, "@catppuccin_flavour", "latte"),
    "catppuccin-nvim": (CATPPUCCIN, "@catppuccin_flavour", "mocha"),
}


def theme_dir(name):
    for base in (USER_THEMES, ROOT / "themes"):
        d = base / name
        if (d / "colors.toml").exists():
            return d
    return None


def reset_block():
    return "# limpa a barra de outro tema\n" + "\n".join(f"set -gu {o}" for o in RESET) + "\n"


def tilde(p):
    s = str(p)
    return "~" + s[len(str(HOME)):] if s.startswith(str(HOME)) else s


def content(name):
    if name in PLUGINS:
        script, opt, val = PLUGINS[name]
        if not Path(script).exists():
            return None, f"plugin não encontrado: {script}"
        body = (f"# barra oficial: {Path(script).parent.name} ({opt} {val})\n"
                f"set -g {opt} '{val}'\n"
                f"if-shell 'test -x {tilde(script)}' 'run-shell {tilde(script)}'\n")
        return body, None
    src = THEMIFY / EXTRAS[name]
    if not src.exists():
        return None, f"arquivo oficial não encontrado: {src}"
    lines = [l for l in src.read_text().splitlines() if not l.startswith("#!")]
    body = f"# barra oficial copiada de {EXTRAS[name].split('/')[0]} ({src.name})\n" + "\n".join(lines).strip() + "\n"
    return body, None


def main(argv):
    if any(a in ("-h", "--help", "help") for a in argv):
        print(__doc__.strip())
        return 0
    listing, dry = "--list" in argv, "--dry-run" in argv
    done = skipped = 0
    for name in sorted(set(EXTRAS) | set(PLUGINS)):
        d = theme_dir(name)
        if not d:
            continue                                   # tema não existe aqui
        body, err = content(name)
        dest = d / "tmux.conf"
        if listing:
            print(f"{name:<24} {'(' + err + ')' if err else tilde(dest)}")
            continue
        if err:
            print(f"! {name}: {err}", file=sys.stderr); skipped += 1; continue
        if dest.exists() and MARK not in dest.read_text().splitlines()[0]:
            print(f"! {name}: {dest} existe e não foi gerado por mim — mantido", file=sys.stderr); skipped += 1; continue
        text = f"{MARK}\n# Carregado por: source-file ~/.config/tmux/theme.conf (depois do tpm)\n\n{reset_block()}\n{body}"
        if dry:
            print(f"  {tilde(dest)}")
        else:
            tmp = dest.with_suffix(".tmp")
            tmp.write_text(text)
            os.replace(tmp, dest)
        done += 1
    if not listing:
        print(f"{done} temas com barra oficial de tmux{' (dry-run)' if dry else ''}; {skipped} pulados", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
