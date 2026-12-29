// Menu de toggles. Abrir: hsapporo shell toggles menu (atalho SUPER+CTRL+O na fase 6).
// ↑/↓ escolhem, Enter/Espaço alternam, Esc fecha.
import QtQuick
import Quickshell
import qs.Commons
import qs.Ui
import qs.services

Scope {
  id: root
  property int current: 0

  OverlayPanel {
    id: panel
    namespace: "hokkaido_sapporo-toggles"
    panelWidth: 420
    panelHeight: Toggles.all.length * (Style.controlHeight + 4) + Style.controlHeight * 2 + Style.padding * 2

    Column {
      id: col
      anchors.fill: parent
      spacing: 4
      focus: true
      Keys.onUpPressed: root.current = (root.current - 1 + Toggles.all.length) % Toggles.all.length
      Keys.onDownPressed: root.current = (root.current + 1) % Toggles.all.length
      Keys.onReturnPressed: Toggles.toggle(Toggles.all[root.current].name)
      Keys.onSpacePressed: Toggles.toggle(Toggles.all[root.current].name)
      Keys.onEscapePressed: panel.close()

      Label { text: "Toggles"; font.bold: true; font.pixelSize: Style.fontLarge; height: Style.controlHeight }
      Repeater {
        model: Toggles.all
        Rectangle {
          required property var modelData
          required property int index
          width: col.width
          height: Style.controlHeight
          radius: Style.radiusSmall
          color: root.current === index ? Theme.hover : "transparent"
          Row {
            anchors.fill: parent
            anchors.leftMargin: Style.spacing
            anchors.rightMargin: Style.spacing
            spacing: Style.spacing
            Icon { glyph: modelData.icon; width: Style.fontLarge * 1.5; anchors.verticalCenter: parent.verticalCenter; color: Toggles.isOn(modelData.name) ? Theme.accent : Theme.darkForeground }
            Label { text: modelData.label; width: parent.width - Style.fontLarge * 1.5 - sw.width - Style.spacing * 2; anchors.verticalCenter: parent.verticalCenter }
            Toggle { id: sw; checked: Toggles.isOn(modelData.name); anchors.verticalCenter: parent.verticalCenter; onToggled: v => Toggles.set(modelData.name, v) }
          }
          MouseArea { anchors.fill: parent; z: -1; hoverEnabled: true; onEntered: root.current = index; onClicked: Toggles.toggle(modelData.name) }
        }
      }
    }
  }

  ShellIpc {
    target: "toggles"
    function menu(): string { panel.open = !panel.open; root.current = 0; return panel.open ? "aberto" : "fechado" }
  }
}
