#!/usr/bin/env bash
# hsapporo dictation — ditado por voz (voz → texto digitado no campo focado).
#   hsapporo dictation start|stop|toggle|status      (atalho ALT+SPACE = toggle)
#
# Backend plugável: lib/dictation/backends/<nome> (ou hsapporo-dictation-<nome> no PATH),
# um executável que aceita start|stop|toggle|status. Escolha em
# ~/.config/hokkaido_sapporo/defaults.toml:   dictation = "voxtype"
set -euo pipefail
ROOT="${HOKKAIDO_SAPPORO_PATH:?}"
DEFAULTS="${XDG_CONFIG_HOME:-$HOME/.config}/hokkaido_sapporo/defaults.toml"

backend=$(awk -F'"' '/^dictation[[:space:]]*=/ {print $2; exit}' "$DEFAULTS" 2>/dev/null || true)
backend="${backend:-voxtype}"
exe="$ROOT/lib/dictation/backends/$backend"
[[ -x $exe ]] || exe=$(command -v "hsapporo-dictation-$backend" || true)
[[ -n $exe && -x $exe ]] || { echo "hsapporo dictation: backend desconhecido: $backend" >&2; exit 1; }

action="${1:-toggle}"
case "$action" in
  start | stop | toggle | status) exec "$exe" "$action" ;;
  -h | --help | help) sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//' ;;
  *) echo "hsapporo dictation: ação desconhecida: $action" >&2; exit 2 ;;
esac
