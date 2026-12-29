import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons
import qs.Ui
import qs.services

// Monitores: lista (só leitura — a config continua no conf/monitor.lua) e brilho por DDC.
BarPopup {
  id: root
  namespace: "hokkaido_sapporo-monitors"
  panelWidth: 380

  Column {
    width: parent.width
    spacing: Style.spacingSmall

    SectionHeader { text: "MONITORES" }
    Repeater {
      model: Hyprland.monitors.values
      Column {
        id: mon
        required property var modelData
        readonly property bool ddc: Brightness.revision >= 0 && Brightness.has(modelData.name)
        width: parent.width
        spacing: 2
        Row {
          spacing: Style.spacing
          Icon { glyph: "󰍹"; color: mon.modelData.focused ? Theme.accent : Theme.foreground }
          Label { text: mon.modelData.name; font.bold: true }
          Label { text: mon.modelData.width + "×" + mon.modelData.height + " @" + mon.modelData.scale + "x"; dim: true }
        }
        Label { text: mon.modelData.description; dim: true; font.pixelSize: Style.fontSmall; width: parent.width }
        Row {
          visible: mon.ddc
          width: parent.width
          spacing: Style.spacing
          Icon { glyph: "󰃟"; anchors.verticalCenter: parent.verticalCenter }
          Slider {
            width: parent.width - Style.controlHeight * 2
            anchors.verticalCenter: parent.verticalCenter
            value: Brightness.revision, Brightness.value(mon.modelData.name)
            onMoved: v => Brightness.set(mon.modelData.name, v)
          }
          Label { text: Math.round((Brightness.revision, Brightness.value(mon.modelData.name)) * 100) + "%"; anchors.verticalCenter: parent.verticalCenter }
        }
        Label { visible: !mon.ddc && !Brightness.detecting; text: "sem controle de brilho (DDC)"; dim: true; font.pixelSize: Style.fontSmall }
      }
    }
    Label { visible: Brightness.detecting; text: "procurando monitores com DDC…"; dim: true }
  }
}
