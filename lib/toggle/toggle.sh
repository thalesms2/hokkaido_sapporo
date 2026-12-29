#!/usr/bin/env bash
# hsapporo toggle — chaves liga/desliga.
#
#   hsapporo toggle                          lista (nome, estado, descrição)
#   hsapporo toggle <nome> [toggle|on|off|status]
#   hsapporo toggle-enabled <nome>           código 0 se ligado (para scripts)
#
# Estado: arquivo-flag em ~/.local/state/hokkaido_sapporo/toggles/ que marca o estado
# fora do padrão: "<nome>-on" para toggles que nascem desligados, "<nome>-off" para os
# que nascem ligados. O shell observa a pasta (indicadores na barra, menu SUPER+CTRL+O).
set -euo pipefail

ROOT="${HOKKAIDO_SAPPORO_PATH:?}"
DIR="${XDG_STATE_HOME:-$HOME/.local/state}/hokkaido_sapporo/toggles"
mkdir -p "$DIR"

# nome|padrão|descrição
TOGGLES=(
  "nightlight|off|luz noturna (hyprsunset 4000K)"
  "dnd|off|não perturbe (só críticas aparecem)"
  "stay-awake|off|ficar acordado (sem lock/tela desligada por inatividade)"
  "bar|on|barra do shell"
  "gaps|on|espaço entre janelas"
  "animations|on|animações do Hyprland"
  "transparency|on|transparência das janelas"
  "suspend|off|suspender por inatividade"
  "wallpaper-engine|on|Wallpaper Engine (desligado = wallpaper do shell)"
  "dictation|off|ditado por voz (serviço voxtype; ocupa ~1,6 GB de VRAM ligado)"
)

die() { echo "hsapporo toggle: $*" >&2; exit 1; }
spec() { local t; for t in "${TOGGLES[@]}"; do [[ ${t%%|*} == "$1" ]] && { printf '%s' "$t"; return 0; }; done; return 1; }
default_of() { local s; s=$(spec "$1"); s=${s#*|}; printf '%s' "${s%%|*}"; }

is_on() {
  local n="$1"
  case "$n" in
    nightlight) systemctl --user is-active -q hsapporo-nightlight.service ;;
    dictation) systemctl --user is-active -q voxtype.service ;;
    wallpaper-engine) [[ $("$ROOT/bin/hsapporo" wallpaper mode) == engine ]] ;;
    *) if [[ $(default_of "$n") == on ]]; then [[ ! -e $DIR/$n-off ]]; else [[ -e $DIR/$n-on ]]; fi ;;
  esac
}

flag() { # nome on|off — grava a flag de acordo com o padrão
  local n="$1" v="$2"
  if [[ $(default_of "$n") == on ]]; then
    [[ $v == off ]] && : > "$DIR/$n-off" || rm -f "$DIR/$n-off"
  else
    [[ $v == on ]] && : > "$DIR/$n-on" || rm -f "$DIR/$n-on"
  fi
}

# valores do Hyprland guardados antes de desligar (para voltar exatamente ao que era)
saved() { local f="$DIR/.$1.saved"; [[ -f $f ]] && cat "$f"; }
hl_get() { hyprctl getoption "$1" 2>/dev/null | awk 'NR==1 { sub(/^[^:]*: /, ""); print }'; }
hl_set() { hyprctl eval "hl.config({ $1 })" >/dev/null; }

apply() {
  local n="$1" v="$2"
  case "$n" in
    nightlight)
      if [[ $v == on ]]; then
        command -v hyprsunset >/dev/null || die "hyprsunset não instalado"
        systemctl --user is-active -q hsapporo-nightlight.service ||
          systemd-run --user --quiet --unit hsapporo-nightlight --description "hokkaido_sapporo: luz noturna" hyprsunset -t "${HSAPPORO_NIGHTLIGHT_TEMP:-4000}"
      else
        systemctl --user stop hsapporo-nightlight.service 2>/dev/null || true
      fi ;;
    dictation)
      command -v voxtype >/dev/null || die "voxtype não instalado"
      if [[ $v == on ]]; then systemctl --user start voxtype.service; else systemctl --user stop voxtype.service; fi ;;
    wallpaper-engine) "$ROOT/bin/hsapporo" wallpaper mode "$([[ $v == on ]] && echo engine || echo shell)" >/dev/null ;;
    gaps)
      if [[ $v == off ]]; then
        printf '%s|%s\n' "$(hl_get general:gaps_in | awk '{print $1}')" "$(hl_get general:gaps_out | awk '{print $1}')" > "$DIR/.gaps.saved"
        hl_set "general = { gaps_in = 0, gaps_out = 0 }"
      else
        local s; s=$(saved gaps); s=${s:-5|10}
        hl_set "general = { gaps_in = ${s%%|*}, gaps_out = ${s#*|} }"
      fi ;;
    animations) hl_set "animations = { enabled = $([[ $v == on ]] && echo true || echo false) }" ;;
    transparency)
      if [[ $v == off ]]; then
        printf '%s|%s\n' "$(hl_get decoration:active_opacity)" "$(hl_get decoration:inactive_opacity)" > "$DIR/.transparency.saved"
        hl_set "decoration = { active_opacity = 1.0, inactive_opacity = 1.0 }"
      else
        local s; s=$(saved transparency); s=${s:-1.0|1.0}
        hl_set "decoration = { active_opacity = ${s%%|*}, inactive_opacity = ${s#*|} }"
      fi ;;
  esac
  case "$n" in nightlight | wallpaper-engine | dictation) ;; *) flag "$n" "$v" ;; esac
}

list() {
  local t n
  for t in "${TOGGLES[@]}"; do
    n=${t%%|*}
    printf '%-17s %-9s %s\n' "$n" "$(is_on "$n" && echo ligado || echo desligado)" "${t##*|}"
  done
}

case "${1:-}" in
  "" | list) list; exit 0 ;;
  -h | --help | help) sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
  --enabled) spec "${2:-}" >/dev/null || die "toggle desconhecido: ${2:-}"; is_on "$2"; exit ;;
esac

name="$1" action="${2:-toggle}"
spec "$name" >/dev/null || die "toggle desconhecido: $name (veja: hsapporo toggle)"
case "$action" in
  status) is_on "$name" && echo ligado || echo desligado ;;
  on | off) apply "$name" "$action"; echo "$name: $( [[ $action == on ]] && echo ligado || echo desligado)" ;;
  toggle) if is_on "$name"; then apply "$name" off; echo "$name: desligado"; else apply "$name" on; echo "$name: ligado"; fi ;;
  *) die "ação desconhecida: $action (toggle|on|off|status)" ;;
esac
