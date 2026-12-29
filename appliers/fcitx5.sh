#!/usr/bin/env bash
# As entradas Image= do tema procuram os ícones na própria pasta do tema:
# usa os do tema padrão do fcitx5 (são cinza neutro, servem para qualquer paleta).
dir=$(dirname "$HSAPPORO_DEST")
for glyph in /usr/share/fcitx5/themes/default/*.svg; do
  # cópia (não link): o tema instalado fica completo por si só
  [[ -e $glyph ]] && { rm -f "$dir/${glyph##*/}"; cp "$glyph" "$dir/${glyph##*/}"; }
done
# O classicui só relê o tema quando recarrega a config; nunca inicia o fcitx5 só para isso.
busctl --user --auto-start=no call org.fcitx.Fcitx5 /controller org.fcitx.Fcitx.Controller1 \
  ReloadAddonConfig s classicui >/dev/null 2>&1 || true
