#!/usr/bin/env bash
# Recarrega o Hyprland, mas só se a config já carrega o conf/theme.lua.
grep -qs 'conf\.theme' "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprland.lua" || exit 0
command -v hyprctl >/dev/null && [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]] || exit 0
hyprctl reload >/dev/null
