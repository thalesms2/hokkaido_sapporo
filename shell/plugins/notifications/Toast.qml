import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.Commons
import qs.Ui
import qs.services

// Um aviso. Clique: ação padrão (ou fecha). Passar o mouse pausa o tempo.
Card {
  id: root
  property var notification
  property bool compact: false      // no histórico: sem timer
  signal closed()

  readonly property bool critical: notification && notification.urgency === NotificationUrgency.Critical
  readonly property int timeout: !notification ? 0 : critical ? 0 : notification.expireTimeout > 0 ? notification.expireTimeout : 6000

  border.color: critical ? Theme.urgent : Theme.border
  implicitHeight: content.implicitHeight + Style.padding * 2

  Timer {
    running: !root.compact && root.timeout > 0 && !hover.hovered
    interval: root.timeout
    onTriggered: root.closed()
  }
  HoverHandler { id: hover }

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
    onClicked: function(m) {
      if (m.button === Qt.MiddleButton) { root.notification.dismiss(); root.closed(); return }
      var def = root.notification.actions.find(a => a.identifier === "default")
      if (def) def.invoke()
      else Notifications.focusSource(root.notification)
      root.closed()
    }
  }

  Row {
    id: content
    x: Style.padding; y: Style.padding
    width: parent.width - Style.padding * 2
    spacing: Style.spacing

    IconImage {
      id: icon
      implicitSize: 36
      source: root.notification ? Notifications.iconSource(root.notification) : ""
      visible: source != ""
    }

    Column {
      width: parent.width - (icon.visible ? icon.width + Style.spacing : 0) - closeBtn.width
      spacing: 2
      Label {
        width: parent.width
        text: root.notification ? (root.notification.appName || "Notificação") : ""
        dim: true
        font.pixelSize: Style.fontSmall
      }
      Label {
        width: parent.width
        text: root.notification ? root.notification.summary : ""
        font.bold: true
        wrapMode: Text.Wrap
        maximumLineCount: 2
        color: root.critical ? Theme.urgent : Theme.foreground
      }
      Label {
        width: parent.width
        text: root.notification ? root.notification.body : ""
        visible: text !== ""
        textFormat: Text.StyledText
        wrapMode: Text.Wrap
        maximumLineCount: root.compact ? 3 : 5
        onLinkActivated: link => Qt.openUrlExternally(link)
      }
      Flow {
        width: parent.width
        spacing: Style.spacingSmall
        visible: actionsRep.count > 0 || (root.notification ? Notifications.codeOf(root.notification) !== "" : false)
        Button {
          id: codeBtn
          readonly property string code: root.notification ? Notifications.codeOf(root.notification) : ""
          visible: code !== ""
          primary: true
          icon: "󰆏"
          text: "Copiar " + code
          implicitHeight: Style.controlHeight * 0.85
          onClicked: { Notifications.copyCode(code); text = "Copiado (limpa em 1 min)" }
        }
        Repeater {
          id: actionsRep
          model: root.notification ? root.notification.actions.filter(a => a.identifier !== "default") : []
          Button {
            required property var modelData
            text: modelData.text
            implicitHeight: Style.controlHeight * 0.85
            onClicked: { modelData.invoke(); root.closed() }
          }
        }
      }
    }

    IconButton {
      id: closeBtn
      icon: "󰅖"
      size: Style.controlHeight * 0.8
      onClicked: { root.notification.dismiss(); root.closed() }
    }
  }
}
