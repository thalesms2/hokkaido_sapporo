pragma Singleton
import QtQuick
import Quickshell

// Medidas e tipografia. Ajustáveis em [style] no shell.toml do usuário.
Singleton {
  readonly property string font: Config.get("style.font", "FiraCode Nerd Font")
  readonly property string iconFont: Config.get("style.icon-font", font)
  readonly property real fontSize: Config.get("style.font-size", 12)
  readonly property real fontSmall: Math.round(fontSize * 0.85)
  readonly property real fontLarge: Math.round(fontSize * 1.25)
  readonly property real fontHuge: Math.round(fontSize * 2)

  readonly property real radius: Config.get("style.radius", 8)
  readonly property real radiusSmall: Math.max(2, Math.round(radius / 2))
  readonly property real borderWidth: Config.get("style.border-width", 2)

  readonly property real spacing: Config.get("style.spacing", 8)
  readonly property real spacingSmall: Math.round(spacing / 2)
  readonly property real spacingLarge: spacing * 2
  readonly property real padding: Config.get("style.padding", 12)

  readonly property real barHeight: Config.get("style.bar-height", 30)
  readonly property real controlHeight: Math.round(fontSize * 2.4)

  readonly property int animFast: 120
  readonly property int animNormal: 200
  readonly property int animSlow: 320
}
