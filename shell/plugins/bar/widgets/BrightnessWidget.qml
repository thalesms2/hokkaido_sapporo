import QtQuick
import qs.Commons
import qs.services

// Brilho do monitor desta barra (DDC). Roda = ±5%; clique abre o painel de monitores.
BarItem {
  property var screen
  readonly property bool available: !!screen && Brightness.revision >= 0 && Brightness.has(screen.name)
  readonly property real level: available ? (Brightness.revision, Brightness.value(screen.name)) : 0
  icon: level > 0.66 ? "󰃠" : level > 0.33 ? "󰃟" : "󰃞"
  text: Math.round(level * 100) + "%"
  onWheel: d => Brightness.step(screen.name, d * 0.05)
}
