#!/usr/bin/env bash
# Instala o hokkaido_sapporo num Arch (de preferência zerado) COPIANDO os arquivos do repo.
# Depois de instalado, a fonte de verdade é o sistema (~/.config, ~/.local/share/hokkaido_sapporo);
# para trazer mudanças feitas no sistema de volta ao repo: tools/collect.sh
#
#   tools/install.sh [--dry-run] [--force]   instala (não sobrescreve arquivo diferente sem --force)
#   tools/install.sh --uninstall [--dry-run] remove só o que está no registro de instalação
#
# Destinos:
#   ~/.local/share/hokkaido_sapporo/     bin lib themes templates appliers pam nvim (código)
#   ~/.local/bin/hsapporo                script de 2 linhas que chama o de cima
#   ~/.config/quickshell/hokkaido_sapporo/   shell (Quickshell)
#   ~/.config/hypr/conf/clipboard.lua, shell.lua, keybinds.lua
#   ~/.config/systemd/user/hokkaido_sapporo-{shell,clipboard}.service, wallpaperengine-daemon.service
# Não habilita serviços nem mexe em configs existentes do usuário (hyprland.lua etc.).
set -euo pipefail
ROOT="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
REGISTRY="$STATE_HOME/hokkaido_sapporo/install.list"
SHARE="$DATA_HOME/hokkaido_sapporo"

dry=0 force=0 uninstall=0
for a in "$@"; do
  case "$a" in
    --dry-run) dry=1 ;;
    --force) force=1 ;;
    --uninstall) uninstall=1 ;;
    -h | --help) sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "install: opção desconhecida: $a" >&2; exit 1 ;;
  esac
done

run() { if (( dry )); then echo "  [dry-run] $*"; else "$@"; fi; }

# ── desinstalar ──────────────────────────────────────────────────────────────
if (( uninstall )); then
  [[ -f $REGISTRY ]] || { echo "nada registrado em $REGISTRY"; exit 0; }
  echo "Antes: tire os require(\"conf.clipboard\")/require(\"conf.shell\") do hyprland.lua e"
  echo "       systemctl --user disable --now hokkaido_sapporo-shell hokkaido_sapporo-clipboard wallpaperengine-daemon"
  tac "$REGISTRY" | while read -r path; do
    [[ -e $path || -L $path ]] || continue
    echo "remove $path"; run rm -rf "$path"
  done
  (( dry )) || rm -f "$REGISTRY"
  exit 0
fi

# ── instalar ─────────────────────────────────────────────────────────────────
declare -a installed=()
status=0

# copia um arquivo (preserva modo); arquivo existente diferente só com --force
put() {
  local src="$1" dst="$2"
  if [[ -L $dst ]]; then
    echo "troca link por arquivo: $dst"; run rm "$dst"
  elif [[ -e $dst ]]; then
    if cmp -s "$src" "$dst"; then installed+=("$dst"); return; fi
    if (( !force )); then echo "! $dst já existe e é diferente — use --force (ou tools/collect.sh primeiro)" >&2; status=1; return; fi
  fi
  run mkdir -p "$(dirname "$dst")"
  run install -m "$(stat -c %a "$src")" "$src" "$dst"
  installed+=("$dst")
}

# copia uma pasta inteira (arquivo a arquivo, pelo put)
put_tree() {
  local src="$1" dst="$2" f rel
  if [[ -L $dst ]]; then echo "troca link por pasta: $dst"; run rm "$dst"; fi
  while IFS= read -r -d '' f; do
    rel="${f#"$src"/}"
    put "$f" "$dst/$rel"
  done < <(find "$src" -type f ! -name '*.pyc' ! -path '*/__pycache__/*' ! -name 'theme.toml' -print0)
  installed+=("$dst")
}

echo "código → $SHARE"
# instalação antiga por link: a pasta inteira apontava para o repo
if [[ -L $SHARE ]]; then echo "troca link por pasta: $SHARE"; run rm "$SHARE"; fi
for d in bin lib themes templates appliers pam nvim; do put_tree "$ROOT/$d" "$SHARE/$d"; done
put "$ROOT/THIRD_PARTY_NOTICES" "$SHARE/THIRD_PARTY_NOTICES"
installed+=("$SHARE")

echo "barras oficiais de tmux → $SHARE/vendor/tmux/"
if [[ ! -d $SHARE/vendor/tmux/rose-pine ]] && command -v git >/dev/null; then
  run mkdir -p "$SHARE/vendor/tmux"
  run git clone -q --depth 1 https://github.com/rose-pine/tmux "$SHARE/vendor/tmux/rose-pine" || echo "! não consegui baixar rose-pine/tmux (o tema rose-pine usa a barra genérica)" >&2
fi
installed+=("$SHARE/vendor")

echo "comando → ~/.local/bin/hsapporo"
wrapper=$(mktemp)
printf '#!/bin/sh\n# hokkaido_sapporo — instalado por tools/install.sh\nexec "%s/bin/hsapporo" "$@"\n' "$SHARE" > "$wrapper"
chmod 755 "$wrapper"
put "$wrapper" "$HOME/.local/bin/hsapporo"
rm -f "$wrapper"

echo "shell → $CONFIG_HOME/quickshell/hokkaido_sapporo"
put_tree "$ROOT/shell" "$CONFIG_HOME/quickshell/hokkaido_sapporo"

echo "Hyprland → $CONFIG_HOME/hypr/conf/"
put "$ROOT/hypr/clipboard.lua" "$CONFIG_HOME/hypr/conf/clipboard.lua"
put "$ROOT/hypr/shell.lua" "$CONFIG_HOME/hypr/conf/shell.lua"
put "$ROOT/hypr/keybinds.lua" "$CONFIG_HOME/hypr/conf/keybinds.lua"

echo "systemd → $CONFIG_HOME/systemd/user/"
for u in "$ROOT"/systemd/*.service; do put "$u" "$CONFIG_HOME/systemd/user/${u##*/}"; done

if (( !dry )); then
  mkdir -p "$(dirname "$REGISTRY")"
  { [[ -f $REGISTRY ]] && cat "$REGISTRY"; printf '%s\n' "${installed[@]}"; } | awk '!seen[$0]++' > "$REGISTRY.tmp"
  mv "$REGISTRY.tmp" "$REGISTRY"
  command -v systemctl >/dev/null && systemctl --user daemon-reload 2>/dev/null || true
fi

cat <<'EOF'

Próximos passos (cada um com cuidado, numa máquina que já tem config):
  1. hyprland.lua: require("conf.theme"); require("conf.keybinds") ANTES de require("conf.binds");
     require("conf.clipboard") e require("conf.shell") depois
  2. systemctl --user enable --now hokkaido_sapporo-shell hokkaido_sapporo-clipboard wallpaperengine-daemon
  3. hsapporo theme set <tema>
  4. (opcional) hsapporo theme from-nvim — temas a partir dos colorschemes do Neovim (+ barras oficiais de tmux)
EOF
exit $status
