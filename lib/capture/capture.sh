#!/usr/bin/env bash
# hsapporo capture — captura de tela.
#   hsapporo capture text [--lang por+eng]   seleciona uma região, faz OCR e copia o texto (SUPER+CTRL+Print)
#   hsapporo capture record [--no-audio]     liga/desliga a gravação de tela (pelo shell)
#
# Idiomas do OCR: [capture] ocr-lang em ~/.config/hokkaido_sapporo/hokkaido_sapporo.toml (padrão por+eng).
set -euo pipefail
ROOT="${HOKKAIDO_SAPPORO_PATH:?}"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/hokkaido_sapporo/hokkaido_sapporo.toml"

die() { notify-send -a "Captura" -u critical "Captura de texto" "$*" 2>/dev/null || true; echo "hsapporo capture: $*" >&2; exit 1; }

ocr_lang() {
  local l
  l=$(awk -F'"' '/^\[capture\]/ {s=1; next} /^\[/ {s=0} s && /^ocr-lang/ {print $2; exit}' "$CONFIG" 2>/dev/null || true)
  printf '%s' "${l:-por+eng}"
}

text() {
  local lang; lang=$(ocr_lang)
  [[ ${1:-} == --lang ]] && lang="$2"
  for b in grim slurp tesseract wl-copy; do command -v "$b" >/dev/null || die "falta o programa: $b"; done
  TMP_IMG=$(mktemp --suffix=.png); FREEZE=""
  trap 'rm -f "$TMP_IMG"; [[ -n $FREEZE ]] && kill "$FREEZE" 2>/dev/null; true' EXIT
  local tmp="$TMP_IMG"
  # congela a tela enquanto seleciona (opcional: hyprpicker)
  if command -v hyprpicker >/dev/null; then hyprpicker -r -z >/dev/null 2>&1 & FREEZE=$!; sleep 0.15; fi
  local geom
  geom=$(slurp 2>/dev/null) || exit 0          # Esc cancela sem aviso
  grim -g "$geom" "$tmp"
  [[ -n $FREEZE ]] && { kill "$FREEZE" 2>/dev/null || true; FREEZE=""; }
  local out
  out=$(tesseract "$tmp" - -l "$lang" --psm 6 2>/dev/null | sed -e 's/[[:space:]]*$//' | sed -e :a -e '/^\n*$/{$d;N;ba' -e '}')
  [[ -n ${out//[[:space:]]/} ]] || die "nenhum texto encontrado"
  printf '%s' "$out" | wl-copy
  local preview; preview=$(printf '%s' "$out" | head -c 200)
  notify-send -a "Captura" -i edit-copy "Texto copiado ($(printf '%s' "$out" | wc -w) palavras)" "$preview"
}

case "${1:-}" in
  text) shift; text "$@" ;;
  record) shift; "$ROOT/bin/hsapporo" shell recorder "$([[ ${1:-} == --no-audio ]] && echo startMute || echo toggle)" ;;
  *) sed -n '2,6p' "$0" | sed 's/^# \{0,1\}//'; [[ -z ${1:-} || $1 == help ]] || exit 2 ;;
esac
