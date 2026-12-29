#!/usr/bin/env bash
# Converte um arquivo do upstream para os nomes do hokkaido_sapporo.
# É só um PONTO DE PARTIDA: o resultado precisa ser lido e adaptado à mão.
#
# Uso:
#   tools/rebrand.sh <caminho-no-upstream> [destino]   # destino omitido → stdout
#   tools/rebrand.sh -                                  # lê da entrada padrão
#
# No fim, mostra (stderr) as linhas que ainda precisam de atenção.
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=lib/upstream.sh
source "$root/tools/lib/upstream.sh"

usage() { sed -n '2,9p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; }

(( $# >= 1 )) || { usage >&2; exit 1; }
src="$1"
dest="${2:-}"

if [[ $src == "-" ]]; then
  input=$(cat)
else
  [[ $src == /* ]] || src="$UPSTREAM_DIR/$src"
  [[ -f $src ]] || { echo "rebrand: arquivo não encontrado: $src" >&2; exit 1; }
  input=$(<"$src")
fi

n="$UPSTREAM_NAME" N="$UPSTREAM_UPPER" T="$UPSTREAM_TITLE"

# Ordem importa: do mais específico para o mais genérico.
output=$(sed -E \
  -e "s#\\.local/state/$n/current/theme\\.name#.config/hokkaido_sapporo/hokkaido_sapporo.toml#g" \
  -e "s#\\.local/state/$n#.local/state/hokkaido_sapporo#g" \
  -e "s#\\.config/$n#.config/hokkaido_sapporo#g" \
  -e "s#\\.cache/$n#.cache/hokkaido_sapporo#g" \
  -e "s#\\.local/share/$n#.local/share/hokkaido_sapporo#g" \
  -e "s#${N}_PATH#HOKKAIDO_SAPPORO_PATH#g" \
  -e "s#${N}_#HOKKAIDO_SAPPORO_#g" \
  -e "s#$n-shell#hokkaido_sapporo-shell#g" \
  -e "s#$n\\.([a-z])#hokkaido_sapporo.\\1#g" \
  -e "s#$n-([a-z0-9]+)-([a-z0-9-]+)#hsapporo \\1 \\2#g" \
  -e "s#$n-([a-z0-9]+)#hsapporo \\1#g" \
  -e "s#$n([A-Z])#hsapporo\\1#g" \
  -e "s#\\b$n\\b#hsapporo#g" \
  -e "s#$T#hokkaido_sapporo#g" \
  -e "s#$N#HOKKAIDO_SAPPORO#g" \
  <<<"$input")

if [[ -n $dest ]]; then
  mkdir -p "$(dirname "$dest")"
  printf '%s\n' "$output" >"$dest"
  echo "rebrand: escrito em $dest" >&2
else
  printf '%s\n' "$output"
fi

# Relatório do que precisa de revisão manual.
{
  left=$(grep -n -i -- "$n" <<<"$output" || true)
  cmds=$(grep -n -E 'hsapporo [a-z0-9-]+( [a-z0-9-]+)?"' <<<"$output" || true)
  if [[ -n $left ]]; then
    echo "── ainda contém o nome do upstream:"
    sed 's/^/   /' <<<"$left"
  fi
  if [[ -n $cmds ]]; then
    echo "── comandos viraram \"hsapporo <grupo> <ação>\" dentro de aspas;"
    echo "   em listas de argumentos (exec [..]) separe em itens:"
    sed 's/^/   /' <<<"$cmds" | head -40
  fi
} >&2
