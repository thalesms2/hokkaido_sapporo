#!/usr/bin/env bash
# Ghostty recarrega a config (e o tema) com SIGUSR2.
pkill -USR2 -x ghostty 2>/dev/null || true
