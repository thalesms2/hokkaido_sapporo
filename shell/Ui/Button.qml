import QtQuick
import qs.Commons

// Botão com texto e ícone opcional. `primary` usa a cor de destaque.
Rectangle {
  id: root
  property string text: ""
  property string icon: ""
  property bool primary: false
  property bool enabled: true
  signal clicked()

  implicitHeight: Style.controlHeight
  implicitWidth: row.implicitWidth + Style.padding * 2
  radius: Style.radiusSmall
  opacity: enabled ? 1 : 0.5
  color: primary ? (area.pressed ? Util.mix(Theme.accent, Theme.background, 0.2) : area.containsMouse ? Util.mix(Theme.accent, Theme.foreground, 0.12) : Theme.accent)
                 : (area.pressed ? Theme.pressed : area.containsMouse ? Theme.hover : Theme.surfaceAlt)
  Behavior on color { ColorAnimation { duration: Style.animFast } }

  Row {
    id: row
    anchors.centerIn: parent
    spacing: Style.spacingSmall
    Icon { visible: root.icon !== ""; glyph: root.icon; size: Style.fontSize * 1.2; color: label.color; anchors.verticalCenter: parent.verticalCenter }
    Label { id: label; text: root.text; visible: root.text !== ""; color: root.primary ? Theme.background : Theme.foreground; anchors.verticalCenter: parent.verticalCenter }
  }

  MouseArea {
    id: area
    anchors.fill: parent
    hoverEnabled: true
    enabled: root.enabled
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
