#!/usr/bin/env bash
# Procura o nome do upstream em todos os arquivos do repositório que o git
# versionaria (rastreados + não rastreados que não estão no .gitignore).
# Mesma regra do hook de pre-commit, mas sobre a árvore de trabalho inteira.
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=lib/upstream.sh
source "$root/tools/lib/upstream.sh"
cd "$root"

fail=0
while IFS= read -r -d '' file; do
  name_allowed "$file" && continue
  [[ -f $file ]] || continue
  if [[ ${file,,} == *"$UPSTREAM_NAME"* ]]; then
    echo "✗ nome de arquivo: $file"
    fail=1
  fi
  if hits=$(grep -n -i -a -- "$UPSTREAM_NAME" "$file"); then
    echo "✗ $file:"
    sed 's/^/    /' <<<"$hits" | head -20
    fail=1
  fi
done < <(git ls-files -z --cached --others --exclude-standard)

if (( fail )); then exit 1; fi
echo "✓ nenhuma referência ao upstream fora de ${NAME_ALLOWLIST[*]}"
