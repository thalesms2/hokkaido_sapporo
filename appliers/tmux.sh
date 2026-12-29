#!/usr/bin/env bash
# Reaplica as cores em todos os servidores tmux do usuário que estiverem rodando.
command -v tmux >/dev/null || exit 0
for sock in "${TMUX_TMPDIR:-/tmp}/tmux-$(id -u)"/*; do
  [[ -S $sock ]] || continue
  tmux -S "$sock" source-file "$HSAPPORO_DEST" 2>/dev/null || true
done
