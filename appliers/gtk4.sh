#!/usr/bin/env bash
# Avisa os apps GTK/libadwaita se o tema é claro ou escuro.
command -v gsettings >/dev/null || exit 0
case "${HSAPPORO_MODE:-dark}" in
  light) scheme=default ;;
  *) scheme=prefer-dark ;;
esac
gsettings set org.gnome.desktop.interface color-scheme "$scheme" 2>/dev/null || true
