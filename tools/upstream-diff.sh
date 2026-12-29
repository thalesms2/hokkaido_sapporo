#!/usr/bin/env bash
# Mostra o que mudou no upstream entre dois commits, agrupado por área
# (plugin do shell, grupo de scripts, templates, temas…), para decidir o que portar.
#
# Uso:
#   tools/upstream-diff.sh [antigo] [novo]     # padrão: commit fixado → origin/<branch padrão>
#   tools/upstream-diff.sh --fetch [...]       # atualiza o clone antes (git fetch)
#   tools/upstream-diff.sh --files [...]       # lista os arquivos de cada área
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=lib/upstream.sh
source "$root/tools/lib/upstream.sh"

fetch=0 files=0 args=()
for a in "$@"; do
  case "$a" in
    --fetch) fetch=1 ;;
    --files) files=1 ;;
    -h | --help) sed -n '2,8p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) args+=("$a") ;;
  esac
done

[[ -d $UPSTREAM_DIR/.git ]] || { echo "upstream-diff: clone não encontrado em $UPSTREAM_DIR" >&2; exit 1; }
g() { git -C "$UPSTREAM_DIR" "$@"; }

(( fetch )) && g fetch --quiet origin

old="${args[0]:-$UPSTREAM_PINNED}"
if [[ -n ${args[1]:-} ]]; then
  new="${args[1]}"
else
  head_ref=$(g symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null || echo origin/master)
  new="$head_ref"
fi

for rev in "$old" "$new"; do
  g rev-parse --quiet --verify "$rev^{commit}" >/dev/null || {
    echo "upstream-diff: revisão desconhecida: $rev (talvez falte --fetch)" >&2; exit 1; }
done

echo "upstream: $(g rev-parse --short "$old") → $(g rev-parse --short "$new")  ($(g rev-list --count "$old..$new") commits)"
echo

# Classifica cada caminho numa área legível.
area_of() {
  local p="$1" rest
  case "$p" in
    shell/plugins/panels/*) rest=${p#shell/plugins/panels/}; echo "shell · painel ${rest%%/*}" ;;
    shell/plugins/*)        rest=${p#shell/plugins/};        echo "shell · plugin ${rest%%/*}" ;;
    shell/*)                rest=${p#shell/};                 echo "shell · ${rest%%/*}" ;;
    bin/*)
      rest=${p#bin/}; rest=${rest#"$UPSTREAM_NAME"-}
      echo "scripts · ${rest%%-*}" ;;
    default/themed/*)       echo "templates de tema" ;;
    themes/*)               rest=${p#themes/};                echo "tema · ${rest%%/*}" ;;
    default/hypr/*)         echo "hyprland (padrões)" ;;
    default/*)              rest=${p#default/};               echo "padrões · ${rest%%/*}" ;;
    config/*)               rest=${p#config/};                echo "config · ${rest%%/*}" ;;
    *)                      echo "outros · ${p%%/*}" ;;
  esac
}

declare -A count=() list=()
while IFS=$'\t' read -r status path rest; do
  [[ $status == R* ]] && path="$rest"
  a=$(area_of "$path")
  count[$a]=$(( ${count[$a]:-0} + 1 ))
  list[$a]+="    ${status:0:1} $path"$'\n'
done < <(g diff --name-status "$old" "$new")

if (( ${#count[@]} == 0 )); then
  echo "nenhuma mudança"
  exit 0
fi

printf '%s\n' "${!count[@]}" | sort | while IFS= read -r a; do
  printf '%4d  %s\n' "${count[$a]}" "$a"
  if (( files )); then printf "%s" "${list[$a]}"; fi
done
