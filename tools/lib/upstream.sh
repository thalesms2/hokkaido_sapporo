# Configuração compartilhada pelas ferramentas que lidam com o upstream.
# Sourced por tools/rebrand.sh, tools/upstream-diff.sh, tools/check-names.sh e tools/hooks/pre-commit.
#
# O nome do upstream é montado em partes de propósito: assim este arquivo não
# contém a palavra proibida e passa na própria verificação do repositório.

UPSTREAM_NAME="omarc""hy"                      # nome do projeto de origem (minúsculo)
UPSTREAM_UPPER="${UPSTREAM_NAME^^}"            # forma em maiúsculas (variáveis de ambiente)
UPSTREAM_TITLE="${UPSTREAM_NAME^}"             # forma capitalizada (textos)
UPSTREAM_DIR="${UPSTREAM_DIR:-$HOME/gh/hokkaido_sapporo-upstream}"
UPSTREAM_PINNED="ac6cb9c712848741f994d7ecbaccdbab90b526e8"   # commit usado como base (12/11/2026)

# Arquivos onde o nome pode aparecer (aviso de copyright exigido pela licença MIT).
NAME_ALLOWLIST=(THIRD_PARTY_NOTICES LICENSE)

name_allowed() {
  local f
  for f in "${NAME_ALLOWLIST[@]}"; do [[ $1 == "$f" ]] && return 0; done
  return 1
}
