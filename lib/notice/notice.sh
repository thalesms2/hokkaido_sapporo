#!/usr/bin/env bash
# hsapporo notice — avisos rápidos por atalho (viram notificação).
#   hsapporo notice time       data e hora            (SUPER+CTRL+ALT+T)
#   hsapporo notice battery    baterias (mouse etc.)  (SUPER+CTRL+ALT+B)
set -euo pipefail
case "${1:-}" in
  time)
    notify-send -a "Aviso" -i clock -t 4000 "$(LC_TIME=pt_BR.UTF-8 date '+%H:%M')" "$(LC_TIME=pt_BR.UTF-8 date '+%A, %-d de %B de %Y · semana %V')" ;;
  battery)
    out=""
    while read -r dev; do
      [[ $dev == *DisplayDevice ]] && continue
      info=$(upower -i "$dev")
      model=$(awk -F': *' '/model:/ {print $2; exit}' <<<"$info")
      pct=$(awk -F': *' '/percentage:/ {print $2; exit}' <<<"$info")
      state=$(awk -F': *' '/state:/ {print $2; exit}' <<<"$info")
      [[ -n $pct ]] && out+="${model:-dispositivo}: ${pct}${state:+ ($state)}"$'\n'
    done < <(upower -e)
    notify-send -a "Aviso" -i battery -t 5000 "Baterias" "${out:-nenhuma bateria encontrada}" ;;
  *) sed -n '2,4p' "$0" | sed 's/^# \{0,1\}//'; [[ -z ${1:-} || $1 == help ]] || exit 2 ;;
esac
