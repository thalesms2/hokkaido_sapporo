import QtQuick
import Quickshell
import qs.Commons
import qs.Ui

// Conteúdo da tela de bloqueio (um por monitor): relógio, usuário, campo de senha.
Rectangle {
  id: root
  property var service              // Main.qml (estado compartilhado entre monitores)
  property bool primary: false      // o monitor com o campo focado
  color: Theme.darkerBackground

  SystemClock { id: clock; precision: SystemClock.Seconds }

  // fundo: wallpaper do shell se houver, com véu escuro
  Image {
    anchors.fill: parent
    source: root.service.wallpaper
    fillMode: Image.PreserveAspectCrop
    visible: status === Image.Ready
    asynchronous: true
  }
  Rectangle { anchors.fill: parent; color: Util.alpha(Theme.darkerBackground, 0.55) }

  Column {
    anchors.centerIn: parent
    spacing: Style.spacingLarge
    width: 360

    Label {
      anchors.horizontalCenter: parent.horizontalCenter
      text: Qt.formatTime(clock.date, "HH:mm")
      font.pixelSize: 96
      font.bold: true
      color: Theme.foreground
    }
    Label {
      anchors.horizontalCenter: parent.horizontalCenter
      text: Qt.locale("pt_BR").toString(clock.date, "dddd, d 'de' MMMM")
      font.pixelSize: Style.fontLarge
      dim: true
    }

    Item { width: 1; height: Style.spacingLarge }

    Label {
      anchors.horizontalCenter: parent.horizontalCenter
      text: "󰀄  " + root.service.userName
      font.pixelSize: Style.fontLarge
    }

    Rectangle {
      id: field
      width: parent.width
      height: Style.controlHeight * 1.4
      radius: height / 2
      color: Util.alpha(Theme.background, 0.85)
      border.width: 2
      border.color: root.service.failed ? Theme.urgent : input.activeFocus ? Theme.accent : Theme.muted
      Behavior on border.color { ColorAnimation { duration: Style.animFast } }

      TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: Style.padding * 1.5
        anchors.rightMargin: Style.padding * 1.5
        verticalAlignment: TextInput.AlignVCenter
        horizontalAlignment: TextInput.AlignHCenter
        echoMode: TextInput.Password
        passwordCharacter: "●"
        color: Theme.foreground
        font.family: Style.font
        font.pixelSize: Style.fontLarge
        enabled: !root.service.busy
        focus: root.primary
        text: root.service.buffer
        onTextChanged: root.service.buffer = text
        onAccepted: root.service.submit()
        Keys.onEscapePressed: root.service.buffer = ""
      }
      Label {
        anchors.centerIn: parent
        visible: input.text === ""
        text: root.service.busy ? "verificando…" : "senha"
        dim: true
      }
    }

    Label {
      anchors.horizontalCenter: parent.horizontalCenter
      visible: text !== ""
      text: root.service.message
      color: root.service.failed ? Theme.urgent : Theme.darkForeground
    }
    Label {
      anchors.horizontalCenter: parent.horizontalCenter
      visible: root.service.testSeconds > 0
      text: "modo de teste — destrava sozinho em " + root.service.testLeft + " s"
      color: Theme.warning
      font.pixelSize: Style.fontSmall
    }
  }

  Component.onCompleted: if (primary) input.forceActiveFocus()
}
