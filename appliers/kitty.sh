#!/usr/bin/env bash
# kitty recarrega a config (incluindo current-theme.conf) com SIGUSR1.
pkill -USR1 -x kitty 2>/dev/null || true
