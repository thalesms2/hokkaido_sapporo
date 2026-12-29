import QtQuick
import qs.Commons

// Interruptor liga/desliga. Emite toggled(novoValor); quem usa decide se aplica.
Item {
  id: root
  property bool checked: false
  property bool enabled: true
  signal toggled(bool value)

  implicitWidth: Style.controlHeight * 1.7
  implicitHeight: Style.controlHeight * 0.9
  opacity: enabled ? 1 : 0.5

  Rectangle {
    anchors.fill: parent
    radius: height / 2
    color: root.checked ? Theme.accent : Theme.surfaceAlt
    border.width: root.checked ? 0 : 1
    border.color: Theme.muted
    Behavior on color { ColorAnimation { duration: Style.animFast } }

    Rectangle {
      width: parent.height - 6
      height: width
      radius: width / 2
      y: 3
      x: root.checked ? parent.width - width - 3 : 3
      color: root.checked ? Theme.background : Theme.foreground
      Behavior on x { NumberAnimation { duration: Style.animFast; easing.type: Easing.OutCubic } }
    }
  }

  MouseArea {
    anchors.fill: parent
    enabled: root.enabled
    cursorShape: Qt.PointingHandCursor
    onClicked: root.toggled(!root.checked)
  }
}
