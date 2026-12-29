import QtQuick
import Quickshell
import qs.Commons
import qs.Ui
import qs.services

// Lembretes pendentes: tempo restante, cancelar, novo.
BarPopup {
  id: root
  namespace: "hokkaido_sapporo-reminders"
  panelWidth: 340

  Column {
    width: parent.width
    spacing: Style.spacingSmall
    SectionHeader { text: "LEMBRETES" }
    Label { visible: Reminders.count === 0; text: "Nenhum lembrete."; dim: true }
    Repeater {
      model: Reminders.items
      Row {
        required property var modelData
        width: parent.width
        spacing: Style.spacing
        Label { text: Reminders.human(Reminders.left(modelData)); width: 64; color: Theme.magenta; font.bold: true; anchors.verticalCenter: parent.verticalCenter }
        Label { text: modelData.message; width: parent.width - 64 - Style.controlHeight - Style.spacing * 2; anchors.verticalCenter: parent.verticalCenter }
        IconButton { icon: "󰅖"; size: Style.controlHeight * 0.8; onClicked: Reminders.cancel(modelData.id) }
      }
    }
    Separator { width: parent.width }
    Row {
      width: parent.width
      spacing: Style.spacing
      Button { text: "Novo"; icon: "󰀠"; width: (parent.width - Style.spacing) / 2; onClicked: { root.closeRequested(); Quickshell.execDetached([Paths.bin, "shell", "reminders", "create"]) } }
      Button { text: "Limpar"; icon: "󰎟"; enabled: Reminders.count > 0; width: (parent.width - Style.spacing) / 2; onClicked: Reminders.clear() }
    }
  }
}
