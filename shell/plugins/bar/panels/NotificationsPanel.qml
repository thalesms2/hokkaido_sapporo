import QtQuick
import Quickshell
import qs.Commons
import qs.Ui
import qs.services
import "../../notifications" as N

// Histórico de notificações + "não perturbe".
BarPopup {
  id: root
  namespace: "hokkaido_sapporo-notification-center"
  panelWidth: 400

  Column {
    width: parent.width
    spacing: Style.spacing

    Row {
      width: parent.width
      spacing: Style.spacing
      Label { text: "Notificações"; font.bold: true; font.pixelSize: Style.fontLarge; width: parent.width - dndRow.width - Style.spacing; anchors.verticalCenter: parent.verticalCenter }
      Row {
        id: dndRow
        spacing: Style.spacingSmall
        anchors.verticalCenter: parent.verticalCenter
        Label { text: "Não perturbe"; dim: true; anchors.verticalCenter: parent.verticalCenter }
        Toggle { checked: Notifications.dnd; onToggled: v => Notifications.setDnd(v) }
      }
    }

    Label { visible: Notifications.count === 0; text: "Nada por aqui."; dim: true }

    Flickable {
      width: parent.width
      height: Math.min(list.implicitHeight, 520)
      contentHeight: list.implicitHeight
      clip: true
      visible: Notifications.count > 0
      Column {
        id: list
        width: parent.width
        spacing: Style.spacingSmall
        // agrupadas por app (mais recente primeiro); cada pilha mostra 2 e expande ao clicar
        Repeater {
          model: {
            var groups = [], idx = {}
            Notifications.history.slice().reverse().forEach(function(n) {
              var app = n.appName || "Notificação"
              if (idx[app] === undefined) { idx[app] = groups.length; groups.push({ app: app, items: [] }) }
              groups[idx[app]].items.push(n)
            })
            return groups
          }
          Column {
            id: group
            required property var modelData
            property bool expanded: false
            width: list.width
            spacing: Style.spacingSmall
            Row {
              width: parent.width
              spacing: Style.spacing
              Label { text: group.modelData.app; font.bold: true; width: parent.width - more.width - clearApp.width - Style.spacing * 2; anchors.verticalCenter: parent.verticalCenter }
              Label {
                id: more
                visible: group.modelData.items.length > 2
                text: group.expanded ? "recolher" : "+" + (group.modelData.items.length - 2)
                color: Theme.accent
                anchors.verticalCenter: parent.verticalCenter
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: group.expanded = !group.expanded }
              }
              IconButton { id: clearApp; icon: "󰎟"; size: Style.controlHeight * 0.75; onClicked: group.modelData.items.forEach(n => n.dismiss()) }
            }
            Repeater {
              model: group.expanded ? group.modelData.items : group.modelData.items.slice(0, 2)
              N.Toast {
                required property var modelData
                notification: modelData
                compact: true
                width: group.width
                color: Theme.darkBackground
                border.width: 1
                border.color: Util.alpha(Theme.foreground, 0.1)
              }
            }
          }
        }
      }
    }

    Button { visible: Notifications.count > 0; text: "Limpar tudo"; icon: "󰎟"; width: parent.width; onClicked: Notifications.clear() }
  }
}
