#!/usr/bin/env bash
# Traz para o repo o que está instalado no sistema (a fonte de verdade), para commitar.
# É o caminho inverso do tools/install.sh.
#
#   tools/collect.sh [--dry-run]     copia sistema → repo e mostra o que mudou (git status)
#
# Origem → repo:
#   ~/.local/share/hokkaido_sapporo/{bin,lib,themes,templates,appliers,pam,nvim}
#   ~/.config/quickshell/hokkaido_sapporo/   → shell/   (sem theme.toml, que é gerado)
#   ~/.config/hypr/conf/{clipboard,shell,keybinds}.lua → hypr/
#   ~/.config/systemd/user/{hokkaido_sapporo-*,wallpaperengine-daemon}.service → systemd/
# Arquivos que só existem no repo NÃO são apagados (avisa); apague à mão se for o caso.
set -euo pipefail
ROOT="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
SHARE="${XDG_DATA_HOME:-$HOME/.local/share}/hokkaido_sapporo"

dry=0
[[ ${1:-} == --dry-run ]] && dry=1
[[ ${1:-} == -h || ${1:-} == --help ]] && { sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0; }

changed=0
take() { # origem destino-no-repo
  local src="$1" dst="$2"
  [[ -f $src ]] || return 0
  if [[ -f $dst ]] && cmp -s "$src" "$dst"; then return 0; fi
  echo "  ${dst#"$ROOT"/}"
  changed=1
  (( dry )) && return 0
  mkdir -p "$(dirname "$dst")"
  install -m "$(stat -c %a "$src")" "$src" "$dst"
}

take_tree() { # pasta-origem pasta-repo
  local src="$1" dst="$2" f rel
  [[ -d $src && ! -L $src ]] || { echo "! $src não existe (ou ainda é link) — pulado" >&2; return 0; }
  while IFS= read -r -d '' f; do
    rel="${f#"$src"/}"
    # plugin que não existe no repo é de outro projeto (ex.: hokkaido_otaru) — não trazer
    if [[ $rel == plugins/*/* ]]; then
      local pid="${rel#plugins/}"; pid="${pid%%/*}"
      if [[ ! -d $dst/plugins/$pid ]]; then
        [[ " ${skipped_plugins:-} " == *" $pid "* ]] || { echo "  - plugin de outro projeto ignorado: $pid"; skipped_plugins="${skipped_plugins:-} $pid"; }
        continue
      fi
    fi
    take "$f" "$dst/$rel"
  done < <(find "$src" -type f ! -name '*.pyc' ! -path '*/__pycache__/*' ! -name 'theme.toml' ! -name '*.bak*' -print0)
  # só no repo
  while IFS= read -r -d '' f; do
    rel="${f#"$dst"/}"
    [[ -e $src/$rel ]] || echo "  ? só no repo: ${f#"$ROOT"/}"
  done < <(find "$dst" -type f ! -name '*.pyc' ! -path '*/__pycache__/*' ! -name 'theme.toml' -print0)
}

echo "sistema → repo$( (( dry )) && echo ' (dry-run)' || true)"
for d in bin lib themes templates appliers pam nvim; do take_tree "$SHARE/$d" "$ROOT/$d"; done
take_tree "$CONFIG_HOME/quickshell/hokkaido_sapporo" "$ROOT/shell"
take "$CONFIG_HOME/hypr/conf/clipboard.lua" "$ROOT/hypr/clipboard.lua"
take "$CONFIG_HOME/hypr/conf/shell.lua" "$ROOT/hypr/shell.lua"
take "$CONFIG_HOME/hypr/conf/keybinds.lua" "$ROOT/hypr/keybinds.lua"
for u in "$CONFIG_HOME"/systemd/user/hokkaido_sapporo-*.service "$CONFIG_HOME"/systemd/user/wallpaperengine-daemon.service; do
  [[ -f $u && ! -L $u ]] && take "$u" "$ROOT/systemd/${u##*/}"
done

(( changed )) || echo "  nada mudou"
(( dry )) || git -C "$ROOT" status --short
